import 'package:flutter_test/flutter_test.dart';
import 'package:tihoe_dyhanie/src/model/rhythm.dart';

Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

void main() {
  group('Режимы и ритм', () {
    test('по умолчанию: без задержек, вдох 4 с, выдох 6 с, 5 минут', () {
      const r = RhythmSettings.defaults;
      expect(r.isValid, isTrue);
      expect(r.mode, BreathingMode.noHolds);
      expect(r.minutes, 5);
      final p = r.toPattern();
      expect(p.phases.map((e) => e.kind), [PhaseKind.inhale, PhaseKind.exhale]);
      expect(p.cycle, s(10));
      expect(p.isFourPhase, isFalse);
    });

    test('квадратное: одна сторона применяется ко всем четырём фазам', () {
      final r = RhythmSettings.defaults.copyWith(
        mode: BreathingMode.box,
        boxSide: 5,
      );
      final p = r.toPattern();
      expect(p.phases.map((e) => e.kind), [
        PhaseKind.inhale,
        PhaseKind.holdAfterInhale,
        PhaseKind.exhale,
        PhaseKind.holdAfterExhale,
      ]);
      expect(p.phases.every((e) => e.duration == s(5)), isTrue);
      expect(p.isFourPhase, isTrue);
      expect(p.cycle, s(20));
    });

    test(
      'свой ритм: задержки выключены по умолчанию и включаются отдельно',
      () {
        var r = RhythmSettings.defaults.copyWith(mode: BreathingMode.custom);
        expect(r.toPattern().phases.length, 2);
        r = r.copyWith(customHoldInOn: true, customHoldIn: 3);
        expect(r.toPattern().phases.map((e) => e.kind), [
          PhaseKind.inhale,
          PhaseKind.holdAfterInhale,
          PhaseKind.exhale,
        ]);
        expect(r.toPattern().isFourPhase, isFalse);
        r = r.copyWith(customHoldOutOn: true, customHoldOut: 2);
        final p = r.toPattern();
        expect(p.isFourPhase, isTrue);
        expect(p.phases.map((e) => e.duration.inSeconds), [4, 3, 6, 2]);
        expect(p.exhaleEndOffset, s(13));
      },
    );

    test('сброс к примеру меняет только текущий режим', () {
      final r = RhythmSettings.defaults.copyWith(
        mode: BreathingMode.box,
        boxSide: 6,
        simpleInhale: 8,
        minutes: 10,
      );
      final reset = r.resetCurrentMode();
      expect(reset.boxSide, RhythmSettings.defaults.boxSide);
      expect(reset.simpleInhale, 8);
      expect(reset.minutes, 10);
    });
  });

  group('Проверка ввода', () {
    test('отрицательные и нулевые значения отклоняются', () {
      const d = RhythmSettings.defaults;
      expect(d.copyWith(simpleInhale: 0).isValid, isFalse);
      expect(d.copyWith(simpleInhale: -3).isValid, isFalse);
      expect(d.copyWith(simpleExhale: 0).isValid, isFalse);
      expect(d.copyWith(mode: BreathingMode.box, boxSide: 0).isValid, isFalse);
      expect(d.copyWith(mode: BreathingMode.box, boxSide: -1).isValid, isFalse);
      expect(
        d
            .copyWith(
              mode: BreathingMode.custom,
              customHoldInOn: true,
              customHoldIn: 0,
            )
            .isValid,
        isFalse,
      );
      expect(d.copyWith(minutes: 0).isValid, isFalse);
      expect(d.copyWith(minutes: -5).isValid, isFalse);
    });

    test('слишком короткие вдохи и длинные задержки отклоняются', () {
      const d = RhythmSettings.defaults;
      expect(d.copyWith(simpleInhale: 1).isValid, isFalse);
      expect(d.copyWith(simpleExhale: 13).isValid, isFalse);
      expect(
        d
            .copyWith(
              mode: BreathingMode.custom,
              customHoldOutOn: true,
              customHoldOut: 7,
            )
            .isValid,
        isFalse,
      );
      expect(d.copyWith(mode: BreathingMode.box, boxSide: 7).isValid, isFalse);
      expect(d.copyWith(minutes: 61).isValid, isFalse);
    });

    test('выключенная задержка с любым значением не мешает', () {
      final r = RhythmSettings.defaults.copyWith(
        mode: BreathingMode.custom,
        customHoldInOn: false,
        customHoldIn: 0,
      );
      expect(r.isValid, isTrue);
      expect(r.toPattern().phases.length, 2);
    });

    test('некорректный ритм не превращается в план', () {
      expect(
        () => RhythmSettings.defaults.copyWith(simpleInhale: 0).toPattern(),
        throwsA(isA<InvalidRhythmException>()),
      );
      expect(
        () => BreathingPattern([
          const PhaseSpec(PhaseKind.inhale, Duration.zero),
        ]),
        throwsA(isA<InvalidRhythmException>()),
      );
      expect(
        () => BreathingPattern([PhaseSpec(PhaseKind.inhale, s(4))]),
        throwsA(isA<InvalidRhythmException>()),
        reason: 'нет выдоха',
      );
      expect(
        () => BreathingPattern([
          PhaseSpec(PhaseKind.exhale, s(4)),
          PhaseSpec(PhaseKind.inhale, s(4)),
        ]),
        throwsA(isA<InvalidRhythmException>()),
        reason: 'неверный порядок',
      );
      expect(
        () => BreathingPattern([
          PhaseSpec(PhaseKind.inhale, s(4)),
          PhaseSpec(PhaseKind.exhale, s(-1)),
        ]),
        throwsA(isA<InvalidRhythmException>()),
      );
    });

    test('ввод своих минут', () {
      expect(parseMinutesInput('7').value, 7);
      expect(parseMinutesInput(' 12 ').value, 12);
      for (final bad in ['', '  ', 'abc', '0', '61', '-5', '5.5', '1e2']) {
        final r = parseMinutesInput(bad);
        expect(r.value, isNull, reason: bad);
        expect(r.error, isNotNull, reason: bad);
      }
    });
  });

  group('Сохранение', () {
    test('toJson/fromJson сохраняет все поля', () {
      final r = RhythmSettings.defaults.copyWith(
        mode: BreathingMode.custom,
        customInhale: 5,
        customHoldIn: 3,
        customHoldInOn: true,
        customExhale: 7,
        customHoldOut: 2,
        customHoldOutOn: true,
        boxSide: 6,
        minutes: 17,
      );
      expect(RhythmSettings.fromJson(r.toJson()), r);
    });

    test('повреждённые значения заменяются значениями по умолчанию', () {
      final r = RhythmSettings.fromJson({
        'mode': 'unknown',
        'simpleInhale': -4,
        'simpleExhale': 'six',
        'boxSide': 100,
        'minutes': 0,
        'customHoldInOn': 'yes',
      });
      expect(r, RhythmSettings.defaults);
      expect(RhythmSettings.fromJson(null), RhythmSettings.defaults);
      expect(RhythmSettings.fromJson([1, 2]), RhythmSettings.defaults);
    });
  });
}
