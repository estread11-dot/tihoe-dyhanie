import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'rhythm.dart';

/// Плавное ускорение и замедление: скорость равна нулю в начале и в конце
/// фазы, поэтому на стыках фаз нет рывков.
double easeInOutSine(double x) => -(math.cos(math.pi * x) - 1) / 2;

/// План занятия: ритм + заданная длительность.
///
/// Правило завершения: если заданное время заканчивается посреди цикла,
/// цикл доводится до конца выдоха, и только тогда занятие завершается.
/// Если время истекает во время задержки после выдоха (выдох уже
/// завершён), занятие завершается сразу. Поэтому занятие никогда не
/// обрывается на вдохе или задержке после вдоха, а продление не
/// превышает одного неполного цикла.
@immutable
class SessionPlan {
  SessionPlan({required this.pattern, required this.planned})
    : assert(planned > Duration.zero),
      effectiveEnd = _computeEnd(pattern, planned);

  final BreathingPattern pattern;
  final Duration planned;

  /// Фактический момент завершения (активного времени) по правилу выше.
  final Duration effectiveEnd;

  static Duration _computeEnd(BreathingPattern pattern, Duration planned) {
    final cycle = pattern.cycle.inMicroseconds;
    final t = planned.inMicroseconds;
    final k = t ~/ cycle;
    final offset = t - k * cycle;
    if (offset == 0) return planned;
    final exhaleEnd = pattern.exhaleEndOffset.inMicroseconds;
    if (offset <= exhaleEnd) {
      return Duration(microseconds: k * cycle + exhaleEnd);
    }
    return planned; // в задержке после выдоха — завершаем сразу
  }

  /// Дополнительное время сверх заданного (до конца выдоха).
  Duration get extension => effectiveEnd - planned;

  /// Состояние занятия в момент [elapsed] активного (не на паузе) времени.
  /// Чистая функция: одинаковый вход всегда даёт одинаковый результат.
  SessionFrame frameAt(Duration elapsed) {
    final end = effectiveEnd.inMicroseconds;
    var t = elapsed.inMicroseconds;
    if (t < 0) t = 0;
    final finished = t >= end;
    if (finished) t = end;

    final phases = pattern.phases;
    final cycle = pattern.cycle.inMicroseconds;
    var k = t ~/ cycle;
    var offset = t - k * cycle;
    // В момент завершения относим точку к концу предыдущей фазы
    // (например, к концу выдоха), а не к началу следующей.
    if (finished && offset == 0 && k > 0) {
      k -= 1;
      offset = cycle;
    }

    var acc = 0;
    var index = phases.length - 1;
    for (var i = 0; i < phases.length; i++) {
      final d = phases[i].duration.inMicroseconds;
      final inside = finished ? offset <= acc + d : offset < acc + d;
      if (inside) {
        index = i;
        break;
      }
      acc += d;
    }
    // acc — начало найденной фазы внутри цикла.
    acc = 0;
    for (var i = 0; i < index; i++) {
      acc += phases[i].duration.inMicroseconds;
    }
    final phase = phases[index];
    final phaseLen = phase.duration.inMicroseconds;
    final phaseElapsed = offset - acc;
    final progress = (phaseElapsed / phaseLen).clamp(0.0, 1.0);
    final phaseEndAbs = k * cycle + acc + phaseLen;
    final phaseRemaining = math.max(0, math.min(phaseEndAbs, end) - t);

    final exhaleEnd = pattern.exhaleEndOffset.inMicroseconds;
    final completedCycles = k + (offset >= exhaleEnd ? 1 : 0);

    return SessionFrame(
      elapsed: Duration(microseconds: t),
      cycleIndex: k,
      phaseIndex: index,
      phaseCount: phases.length,
      kind: phase.kind,
      phaseDuration: phase.duration,
      phaseElapsed: Duration(microseconds: phaseElapsed),
      phaseRemaining: Duration(microseconds: phaseRemaining),
      progress: progress,
      totalRemaining: Duration(microseconds: end - t),
      completedCycles: completedCycles,
      finished: finished,
    );
  }
}

/// Снимок состояния занятия. Единый источник для таймера, лёгких,
/// диафрагмы, маркера квадрата, текстов и звуковых сигналов.
@immutable
class SessionFrame {
  const SessionFrame({
    required this.elapsed,
    required this.cycleIndex,
    required this.phaseIndex,
    required this.phaseCount,
    required this.kind,
    required this.phaseDuration,
    required this.phaseElapsed,
    required this.phaseRemaining,
    required this.progress,
    required this.totalRemaining,
    required this.completedCycles,
    required this.finished,
  });

  final Duration elapsed;
  final int cycleIndex;
  final int phaseIndex;
  final int phaseCount;
  final PhaseKind kind;
  final Duration phaseDuration;
  final Duration phaseElapsed;
  final Duration phaseRemaining;

  /// Доля пройденной фазы, 0..1 (линейно по времени).
  final double progress;
  final Duration totalRemaining;
  final int completedCycles;
  final bool finished;

  /// Сквозной номер фазы с начала занятия (для определения смены фаз).
  int get phaseSerial => cycleIndex * phaseCount + phaseIndex;

  /// Уровень «наполненности», 0 — после выдоха, 1 — после вдоха.
  /// Непрерывен на стыках фаз.
  double get breath => switch (kind) {
    PhaseKind.inhale => easeInOutSine(progress),
    PhaseKind.holdAfterInhale => 1.0,
    PhaseKind.exhale => 1.0 - easeInOutSine(progress),
    PhaseKind.holdAfterExhale => 0.0,
  };

  /// Направление потока воздуха: +1 внутрь, -1 наружу, 0 — нет движения.
  int get airflow => switch (kind) {
    PhaseKind.inhale => 1,
    PhaseKind.exhale => -1,
    _ => 0,
  };

  /// Целые секунды до конца фазы для обратного отсчёта (4, 3, 2, 1).
  int get phaseSecondsLeft => _ceilSeconds(phaseRemaining);

  /// Целые секунды до конца занятия.
  int get totalSecondsLeft => _ceilSeconds(totalRemaining);

  static int _ceilSeconds(Duration d) {
    final us = d.inMicroseconds;
    if (us <= 0) return 0;
    return (us + Duration.microsecondsPerSecond - 1) ~/
        Duration.microsecondsPerSecond;
  }
}
