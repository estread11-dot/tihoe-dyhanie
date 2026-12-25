import 'package:flutter_test/flutter_test.dart';
import 'package:tihoe_dyhanie/src/model/rhythm.dart';
import 'package:tihoe_dyhanie/src/model/session_controller.dart';
import 'package:tihoe_dyhanie/src/model/session_engine.dart';

Duration s(num seconds) => Duration(microseconds: (seconds * 1e6).round());

/// Шаги кадров округляются до микросекунд — допускаем расхождение в 0.1 мс.
bool near(Duration a, Duration b) => (a - b).inMicroseconds.abs() < 100;

class Harness {
  Harness(
    BreathingPattern pattern, {
    Duration planned = const Duration(minutes: 1),
  }) : clock = FakeClock() {
    controller = SessionController(
      plan: SessionPlan(pattern: pattern, planned: planned),
      clock: clock,
      onCue: cues.add,
      onKeepAwakeChanged: keepAwake.add,
    );
  }

  final FakeClock clock;
  late final SessionController controller;
  final List<SessionCue> cues = [];
  final List<bool> keepAwake = [];

  /// Продвигает время неравными шагами, вызывая tick, как кадры экрана.
  void run(num seconds, {double step = 0.016}) {
    var left = seconds.toDouble();
    var i = 0;
    while (left > 1e-9) {
      // Неравномерные кадры: 16 мс, 33 мс, 7 мс…
      final d = [step, step * 2.1, step * 0.45][i++ % 3].clamp(0.0, left);
      clock.advance(s(d));
      controller.tick();
      left -= d;
    }
  }
}

BreathingPattern box(int side) => RhythmSettings.defaults
    .copyWith(mode: BreathingMode.box, boxSide: side)
    .toPattern();

void main() {
  test('старт: вдох, сигнал вдоха, экран удерживается', () {
    final h = Harness(box(4));
    h.controller.start();
    expect(h.controller.status, SessionStatus.running);
    expect(h.controller.frame.kind, PhaseKind.inhale);
    expect(h.cues, [SessionCue.inhale]);
    expect(h.keepAwake, [true]);
  });

  test('полный цикл квадратного дыхания и сигналы каждой фазы', () {
    final h = Harness(box(4));
    h.controller.start();
    final seen = <PhaseKind>[];
    for (var i = 0; i < 17 * 10; i++) {
      h.clock.advance(s(0.1));
      h.controller.tick();
      final k = h.controller.frame.kind;
      if (seen.isEmpty || seen.last != k) seen.add(k);
    }
    expect(seen, [
      PhaseKind.inhale,
      PhaseKind.holdAfterInhale,
      PhaseKind.exhale,
      PhaseKind.holdAfterExhale,
      PhaseKind.inhale,
    ]);
    expect(h.cues, [
      SessionCue.inhale,
      SessionCue.holdAfterInhale,
      SessionCue.exhale,
      SessionCue.holdAfterExhale,
      SessionCue.inhale,
    ]);
    expect(h.controller.frame.completedCycles, 1);
  });

  group('Пауза и продолжение посреди каждой фазы', () {
    for (final (phase, at) in [
      (PhaseKind.inhale, 1.5),
      (PhaseKind.holdAfterInhale, 5.5),
      (PhaseKind.exhale, 9.5),
      (PhaseKind.holdAfterExhale, 13.5),
    ]) {
      test(phase.fullName, () {
        final h = Harness(box(4));
        h.controller.start();
        h.run(at);
        expect(h.controller.frame.kind, phase);
        final before = h.controller.frame;

        h.controller.pause();
        expect(h.controller.status, SessionStatus.paused);
        expect(h.controller.pauseReason, PauseReason.user);
        expect(h.keepAwake.last, isFalse);

        // Время идёт, но отсчёт, анимация и маркер стоят на месте.
        h.clock.advance(s(45));
        h.controller.tick();
        final during = h.controller.frame;
        expect(during.elapsed, before.elapsed);
        expect(during.progress, before.progress);
        expect(during.breath, before.breath);
        expect(
          h.controller.display.value.phaseSecondsLeft,
          before.phaseSecondsLeft,
        );

        final cuesBefore = h.cues.length;
        h.controller.resume();
        expect(h.controller.status, SessionStatus.running);
        expect(h.keepAwake.last, isTrue);
        // Продолжение с того же места, без лишнего сигнала.
        final after = h.controller.frame;
        expect(after.kind, phase);
        expect(
          (after.elapsed - before.elapsed).inMicroseconds.abs(),
          lessThan(1),
        );
        expect(after.progress, closeTo(before.progress, 1e-9));
        expect(h.cues.length, cuesBefore);

        // Дальше фаза заканчивается вовремя (через оставшиеся 2.5 с).
        h.run(2.4);
        expect(h.controller.frame.kind, phase);
        h.run(0.2);
        expect(h.controller.frame.kind, isNot(phase));
        expect(near(h.controller.activeElapsed, s(at + 2.6)), isTrue);
      });
    }
  });

  test('время на паузе не входит в продолжительность практики', () {
    final h = Harness(box(4));
    h.controller.start();
    h.run(10);
    h.controller.pause(PauseReason.background);
    expect(h.controller.pauseReason, PauseReason.background);
    h.clock.advance(const Duration(minutes: 7));
    h.controller.resume();
    h.run(50.5);
    expect(h.controller.isFinished, isTrue);
    final result = h.controller.result!;
    expect(result.activeDuration, s(60));
    expect(result.reachedPlannedEnd, isTrue);
    expect(result.completedCycles, 4); // 3 полных + выдох четвёртого
    expect(h.cues.last, SessionCue.finish);
    expect(h.keepAwake.last, isFalse);
  });

  test('завершение пользователем раньше срока', () {
    final h = Harness(box(4));
    h.controller.start();
    h.run(30);
    h.controller.finishEarly();
    final result = h.controller.result!;
    expect(result.reachedPlannedEnd, isFalse);
    expect(near(result.activeDuration, s(30)), isTrue);
    expect(result.completedCycles, 2); // выдохи на 12 с и 28 с
    expect(h.cues.contains(SessionCue.finish), isFalse);
    // Повторные вызовы ничего не ломают.
    h.controller.finishEarly();
    h.controller.pause();
    h.controller.resume();
    expect(h.controller.isFinished, isTrue);
  });

  test('завершение из паузы', () {
    final h = Harness(box(4));
    h.controller.start();
    h.run(6);
    h.controller.pause();
    h.clock.advance(s(100));
    h.controller.finishEarly();
    expect(near(h.controller.result!.activeDuration, s(6)), isTrue);
  });

  test('большой разрыв между кадрами: фаза определяется по времени', () {
    final h = Harness(box(4), planned: const Duration(minutes: 5));
    h.controller.start();
    h.clock.advance(s(37));
    h.controller.tick();
    // 37 с = 2 цикла (32 с) + 5 с → задержка после вдоха.
    expect(h.controller.frame.kind, PhaseKind.holdAfterInhale);
    expect(h.controller.frame.completedCycles, 2);
    expect(h.cues, [SessionCue.inhale, SessionCue.holdAfterInhale]);
  });

  test('отображаемое состояние меняется не чаще раза в секунду', () {
    final h = Harness(box(4));
    var changes = 0;
    h.controller.display.addListener(() => changes++);
    h.controller.start();
    h.run(10, step: 0.016);
    // ~10 изменений секунд (+ смены фаз совпадают с секундами).
    expect(changes, inInclusiveRange(10, 13));
  });
}
