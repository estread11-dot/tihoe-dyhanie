import 'package:flutter/foundation.dart';

import 'rhythm.dart';
import 'session_engine.dart';

/// Монотонные часы. В приложении — [StopwatchClock], в тестах — [FakeClock].
abstract class MonotonicClock {
  Duration get now;
}

class StopwatchClock implements MonotonicClock {
  StopwatchClock() : _sw = Stopwatch()..start();
  final Stopwatch _sw;
  @override
  Duration get now => _sw.elapsed;
}

class FakeClock implements MonotonicClock {
  FakeClock([this._now = Duration.zero]);
  Duration _now;
  @override
  Duration get now => _now;
  void advance(Duration d) => _now += d;
}

/// Источник кадра для отрисовки анимации.
abstract interface class FrameSource implements Listenable {
  SessionFrame get frame;
  bool get isPaused;
}

enum SessionStatus { notStarted, running, paused, finished }

/// Почему занятие приостановлено.
enum PauseReason {
  /// Пользователь нажал «Пауза».
  user,

  /// Приложение свёрнуто, экран погас или вкладка браузера скрыта.
  background,
}

/// Сигнал для звука и вибрации.
enum SessionCue { inhale, holdAfterInhale, exhale, holdAfterExhale, finish }

SessionCue cueForPhase(PhaseKind kind) => switch (kind) {
  PhaseKind.inhale => SessionCue.inhale,
  PhaseKind.holdAfterInhale => SessionCue.holdAfterInhale,
  PhaseKind.exhale => SessionCue.exhale,
  PhaseKind.holdAfterExhale => SessionCue.holdAfterExhale,
};

@immutable
class SessionResult {
  const SessionResult({
    required this.activeDuration,
    required this.completedCycles,
    required this.reachedPlannedEnd,
    required this.plan,
  });

  /// Фактическое время практики без пауз.
  final Duration activeDuration;
  final int completedCycles;

  /// true — занятие дошло до конца; false — завершено пользователем раньше.
  final bool reachedPlannedEnd;
  final SessionPlan plan;
}

/// Текстовое состояние, которое меняется не чаще раза в секунду.
/// Отделено от покадрового состояния, чтобы не перестраивать тексты
/// и не перегружать экранных дикторов.
@immutable
class SessionDisplay {
  const SessionDisplay({
    required this.status,
    required this.pauseReason,
    required this.kind,
    required this.phaseIndex,
    required this.phaseCount,
    required this.phaseSecondsLeft,
    required this.totalSecondsLeft,
    required this.completedCycles,
  });

  final SessionStatus status;
  final PauseReason? pauseReason;
  final PhaseKind kind;
  final int phaseIndex;
  final int phaseCount;
  final int phaseSecondsLeft;
  final int totalSecondsLeft;
  final int completedCycles;

  @override
  bool operator ==(Object other) =>
      other is SessionDisplay &&
      other.status == status &&
      other.pauseReason == pauseReason &&
      other.kind == kind &&
      other.phaseIndex == phaseIndex &&
      other.phaseCount == phaseCount &&
      other.phaseSecondsLeft == phaseSecondsLeft &&
      other.totalSecondsLeft == totalSecondsLeft &&
      other.completedCycles == completedCycles;

  @override
  int get hashCode => Object.hash(
    status,
    pauseReason,
    kind,
    phaseIndex,
    phaseCount,
    phaseSecondsLeft,
    totalSecondsLeft,
    completedCycles,
  );
}

/// Управляет занятием. Время берётся из монотонных часов; положение в
/// цикле всегда вычисляется из накопленного активного времени, поэтому
/// пропущенные или неравномерные кадры не накапливают ошибку.
///
/// Слушатели ([addListener]) уведомляются на каждом обновлении — это
/// используется для перерисовки анимации. Для текста есть [display].
class SessionController extends ChangeNotifier implements FrameSource {
  SessionController({
    required this.plan,
    required this._clock,
    this.onCue,
    this.onKeepAwakeChanged,
  }) : _frame = plan.frameAt(Duration.zero) {
    display = ValueNotifier(_makeDisplay());
  }

  final SessionPlan plan;
  final MonotonicClock _clock;

  /// Вызывается в начале каждой фазы и по завершении занятия.
  final void Function(SessionCue cue)? onCue;

  /// Просьба удерживать экран включённым (true) или отпустить (false).
  final void Function(bool keepAwake)? onKeepAwakeChanged;

  late final ValueNotifier<SessionDisplay> display;

  SessionStatus _status = SessionStatus.notStarted;
  PauseReason? _pauseReason;
  Duration _accumulated = Duration.zero;
  Duration _runStartedAt = Duration.zero;
  SessionFrame _frame;
  int _lastSerial = -1;
  SessionResult? _result;
  bool _disposed = false;

  SessionStatus get status => _status;
  PauseReason? get pauseReason => _pauseReason;
  @override
  SessionFrame get frame => _frame;
  SessionResult? get result => _result;
  bool get isRunning => _status == SessionStatus.running;
  @override
  bool get isPaused => _status == SessionStatus.paused;
  bool get isFinished => _status == SessionStatus.finished;

  /// Активное время (без пауз).
  Duration get activeElapsed {
    if (_status == SessionStatus.running) {
      return _accumulated + (_clock.now - _runStartedAt);
    }
    return _accumulated;
  }

  void start() {
    if (_status != SessionStatus.notStarted) return;
    _status = SessionStatus.running;
    _runStartedAt = _clock.now;
    _accumulated = Duration.zero;
    onKeepAwakeChanged?.call(true);
    _update();
  }

  void pause([PauseReason reason = PauseReason.user]) {
    if (_status != SessionStatus.running) return;
    _accumulated += _clock.now - _runStartedAt;
    _status = SessionStatus.paused;
    _pauseReason = reason;
    onKeepAwakeChanged?.call(false);
    _update();
  }

  void resume() {
    if (_status != SessionStatus.paused) return;
    _status = SessionStatus.running;
    _pauseReason = null;
    _runStartedAt = _clock.now;
    onKeepAwakeChanged?.call(true);
    _update();
  }

  void togglePause() => isRunning ? pause() : resume();

  /// Вызывается на каждом кадре, пока занятие идёт.
  void tick() {
    if (_status == SessionStatus.running) _update();
  }

  /// Завершение по желанию пользователя.
  void finishEarly() {
    if (_status == SessionStatus.finished ||
        _status == SessionStatus.notStarted) {
      return;
    }
    if (_status == SessionStatus.running) {
      _accumulated += _clock.now - _runStartedAt;
    }
    _frame = plan.frameAt(_accumulated);
    _finish(reachedEnd: false);
  }

  void _update() {
    _frame = plan.frameAt(activeElapsed);
    if (_frame.finished) {
      _accumulated = plan.effectiveEnd;
      _finish(reachedEnd: true);
      return;
    }
    if (_status == SessionStatus.running && _frame.phaseSerial != _lastSerial) {
      _lastSerial = _frame.phaseSerial;
      onCue?.call(cueForPhase(_frame.kind));
    }
    _publish();
  }

  void _finish({required bool reachedEnd}) {
    final wasRunning = _status == SessionStatus.running;
    _status = SessionStatus.finished;
    _pauseReason = null;
    _result = SessionResult(
      activeDuration: _accumulated,
      completedCycles: _frame.completedCycles,
      reachedPlannedEnd: reachedEnd,
      plan: plan,
    );
    if (wasRunning) onKeepAwakeChanged?.call(false);
    if (reachedEnd) onCue?.call(SessionCue.finish);
    _publish();
  }

  SessionDisplay _makeDisplay() => SessionDisplay(
    status: _status,
    pauseReason: _pauseReason,
    kind: _frame.kind,
    phaseIndex: _frame.phaseIndex,
    phaseCount: _frame.phaseCount,
    phaseSecondsLeft: _frame.phaseSecondsLeft,
    totalSecondsLeft: _frame.totalSecondsLeft,
    completedCycles: _frame.completedCycles,
  );

  void _publish() {
    if (_disposed) return;
    display.value = _makeDisplay();
    notifyListeners();
  }

  @override
  void dispose() {
    if (_status == SessionStatus.running) onKeepAwakeChanged?.call(false);
    _disposed = true;
    display.dispose();
    super.dispose();
  }
}
