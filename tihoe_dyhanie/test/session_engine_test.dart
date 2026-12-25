import 'package:flutter_test/flutter_test.dart';
import 'package:tihoe_dyhanie/src/model/rhythm.dart';
import 'package:tihoe_dyhanie/src/model/session_engine.dart';

Duration s(num seconds) => Duration(microseconds: (seconds * 1e6).round());

BreathingPattern box(int side) => RhythmSettings.defaults
    .copyWith(mode: BreathingMode.box, boxSide: side)
    .toPattern();

BreathingPattern simple(int inhale, int exhale) => RhythmSettings.defaults
    .copyWith(simpleInhale: inhale, simpleExhale: exhale)
    .toPattern();

void main() {
  group('Смена фаз квадратного дыхания', () {
    final plan = SessionPlan(pattern: box(4), planned: s(60));

    test('полный цикл: вдох → задержка → выдох → задержка → вдох', () {
      final expected = <(num, PhaseKind, int, int)>[
        (0, PhaseKind.inhale, 0, 4),
        (3.99, PhaseKind.inhale, 0, 1),
        (4, PhaseKind.holdAfterInhale, 1, 4),
        (7.5, PhaseKind.holdAfterInhale, 1, 1),
        (8, PhaseKind.exhale, 2, 4),
        (12, PhaseKind.holdAfterExhale, 3, 4),
        (15.999, PhaseKind.holdAfterExhale, 3, 1),
        (16, PhaseKind.inhale, 0, 4),
      ];
      for (final (t, kind, index, secondsLeft) in expected) {
        final f = plan.frameAt(s(t));
        expect(f.kind, kind, reason: 't=$t');
        expect(f.phaseIndex, index, reason: 't=$t');
        expect(f.phaseSecondsLeft, secondsLeft, reason: 't=$t');
        expect(f.finished, isFalse);
      }
    });

    test('прогресс фазы линеен и маркер проходит сторону ровно за фазу', () {
      expect(plan.frameAt(s(0)).progress, 0);
      expect(plan.frameAt(s(1)).progress, closeTo(0.25, 1e-9));
      expect(plan.frameAt(s(2)).progress, closeTo(0.5, 1e-9));
      expect(plan.frameAt(s(6)).progress, closeTo(0.5, 1e-9));
      expect(plan.frameAt(s(3.999999)).progress, closeTo(1, 1e-5));
    });

    test('подсчёт циклов: цикл засчитывается после выдоха', () {
      expect(plan.frameAt(s(11.9)).completedCycles, 0);
      expect(plan.frameAt(s(12)).completedCycles, 1);
      expect(plan.frameAt(s(16)).completedCycles, 1);
      expect(plan.frameAt(s(27.9)).completedCycles, 1);
      expect(plan.frameAt(s(28)).completedCycles, 2);
    });

    test('уровень дыхания: 1 в задержке после вдоха, 0 после выдоха', () {
      expect(plan.frameAt(s(0)).breath, closeTo(0, 1e-9));
      expect(plan.frameAt(s(2)).breath, closeTo(0.5, 1e-9));
      expect(plan.frameAt(s(5)).breath, 1);
      expect(plan.frameAt(s(10)).breath, closeTo(0.5, 1e-9));
      expect(plan.frameAt(s(13)).breath, 0);
      expect(plan.frameAt(s(5)).airflow, 0);
      expect(plan.frameAt(s(1)).airflow, 1);
      expect(plan.frameAt(s(9)).airflow, -1);
    });
  });

  group('Завершение занятия', () {
    test('время кратно циклу — завершение ровно в срок', () {
      final plan = SessionPlan(pattern: simple(4, 6), planned: s(60));
      expect(plan.effectiveEnd, s(60));
      final end = plan.frameAt(s(60));
      expect(end.finished, isTrue);
      expect(end.completedCycles, 6);
      expect(end.kind, PhaseKind.exhale);
      expect(end.progress, 1);
      expect(end.totalSecondsLeft, 0);
    });

    test('время истекает на вдохе — цикл доводится до конца выдоха', () {
      final plan = SessionPlan(pattern: simple(4, 6), planned: s(62));
      expect(plan.effectiveEnd, s(70));
      expect(plan.extension, s(8));
      expect(plan.frameAt(s(65)).finished, isFalse);
      final end = plan.frameAt(s(70));
      expect(end.finished, isTrue);
      expect(end.kind, PhaseKind.exhale);
      expect(end.completedCycles, 7);
      expect(end.breath, closeTo(0, 1e-9));
    });

    test('время истекает в задержке после вдоха — тоже до конца выдоха', () {
      // Квадрат 4 с: 3 полных цикла = 48 с, далее вдох до 52, задержка до 56.
      final plan = SessionPlan(pattern: box(4), planned: s(54));
      expect(plan.effectiveEnd, s(60));
      expect(plan.frameAt(s(60)).completedCycles, 4);
    });

    test('время истекает в задержке после выдоха — завершение сразу', () {
      final plan = SessionPlan(pattern: box(4), planned: s(63));
      expect(plan.effectiveEnd, s(63));
      final end = plan.frameAt(s(63));
      expect(end.finished, isTrue);
      expect(end.kind, PhaseKind.holdAfterExhale);
      expect(end.completedCycles, 4);
      expect(end.phaseSecondsLeft, 0);
    });

    test('за пределами конца кадр не меняется', () {
      final plan = SessionPlan(pattern: box(4), planned: s(60));
      final a = plan.frameAt(s(60));
      final b = plan.frameAt(s(600));
      expect(b.elapsed, a.elapsed);
      expect(b.completedCycles, a.completedCycles);
      expect(b.finished, isTrue);
    });

    test('отрицательное время трактуется как начало', () {
      final plan = SessionPlan(pattern: box(4), planned: s(60));
      final f = plan.frameAt(s(-5));
      expect(f.elapsed, Duration.zero);
      expect(f.kind, PhaseKind.inhale);
    });
  });

  group('Отсутствие скачков', () {
    for (final pattern in [box(4), simple(3, 7), box(2)]) {
      test(
        'уровень дыхания непрерывен на всём занятии (${pattern.describe()})',
        () {
          final plan = SessionPlan(pattern: pattern, planned: s(120));
          double? prev;
          // Шаг 5 мс — как частые кадры. Максимальная скорость изменения
          // easeInOutSine — pi/2 за фазу; для фазы 2 с это ~0.004 за 5 мс.
          for (var ms = 0; ms <= plan.effectiveEnd.inMilliseconds; ms += 5) {
            final b = plan.frameAt(Duration(milliseconds: ms)).breath;
            if (prev != null) {
              expect((b - prev).abs(), lessThan(0.01), reason: 't=${ms}ms');
            }
            prev = b;
          }
        },
      );
    }

    test('оставшееся время не растёт и уменьшается на 1 с в секунду', () {
      final plan = SessionPlan(pattern: box(4), planned: s(60));
      var prev = plan.frameAt(Duration.zero).totalSecondsLeft;
      expect(prev, 60);
      for (var ms = 0; ms <= 60000; ms += 250) {
        final left = plan.frameAt(Duration(milliseconds: ms)).totalSecondsLeft;
        expect(left, lessThanOrEqualTo(prev));
        expect(prev - left, lessThanOrEqualTo(1));
        prev = left;
      }
      expect(prev, 0);
    });

    test('вычисление по времени: результат не зависит от числа вызовов', () {
      final plan = SessionPlan(pattern: box(4), planned: s(600));
      // Миллион «тиков» по 0.3 мс дали бы дрейф при счёте вызовов; здесь
      // кадр — функция времени, поэтому 5 минут 17.3 с дают одно и то же.
      final direct = plan.frameAt(s(317.3));
      var t = Duration.zero;
      for (var i = 0; i < 1000; i++) {
        t += s(0.3173);
      }
      final stepped = plan.frameAt(t);
      expect(stepped.kind, direct.kind);
      expect(stepped.phaseSecondsLeft, direct.phaseSecondsLeft);
      expect(stepped.completedCycles, direct.completedCycles);
    });
  });
}
