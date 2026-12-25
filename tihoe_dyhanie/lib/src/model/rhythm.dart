import 'package:flutter/foundation.dart';

/// Фаза дыхательного цикла.
enum PhaseKind {
  inhale,
  holdAfterInhale,
  exhale,
  holdAfterExhale;

  bool get isHold =>
      this == PhaseKind.holdAfterInhale || this == PhaseKind.holdAfterExhale;

  /// Короткое название фазы для крупной надписи.
  String get title => switch (this) {
    PhaseKind.inhale => 'Вдох',
    PhaseKind.exhale => 'Выдох',
    PhaseKind.holdAfterInhale || PhaseKind.holdAfterExhale => 'Задержка',
  };

  /// Уточнение для задержек.
  String? get subtitle => switch (this) {
    PhaseKind.holdAfterInhale => 'после вдоха',
    PhaseKind.holdAfterExhale => 'после выдоха',
    _ => null,
  };

  /// Полное название (для подписей и экранных дикторов).
  String get fullName => subtitle == null ? title : '$title $subtitle';
}

/// Режим дыхания.
enum BreathingMode {
  noHolds,
  box,
  custom;

  String get title => switch (this) {
    BreathingMode.noHolds => 'Без задержек',
    BreathingMode.box => 'Квадратное дыхание',
    BreathingMode.custom => 'Свой ритм',
  };

  String get shortTitle => switch (this) {
    BreathingMode.noHolds => 'Без задержек',
    BreathingMode.box => 'Квадратное',
    BreathingMode.custom => 'Свой ритм',
  };

  /// Короткий подзаголовок для карточки выбора режима.
  String get tagline => switch (this) {
    BreathingMode.noHolds => 'Вдох и выдох без задержек',
    BreathingMode.box => 'Четыре равные фазы с задержками',
    BreathingMode.custom => 'Каждая фаза настраивается отдельно',
  };

  String get description => switch (this) {
    BreathingMode.noHolds =>
      'Только вдох и выдох, без задержек. Спокойный непрерывный ритм.',
    BreathingMode.box =>
      'Вдох, задержка, выдох, задержка — четыре фазы одинаковой длины. '
          'Вы задаёте длину одной стороны квадрата.',
    BreathingMode.custom =>
      'Длительность каждой фазы настраивается отдельно, задержки можно '
          'включить или выключить.',
  };
}

/// Допустимые границы значений. Короткие вдохи и выдохи (менее 2 секунд)
/// исключены, чтобы не подталкивать к учащённому дыханию; задержки
/// ограничены, потому что длительные задержки не являются целью практики.
abstract final class RhythmLimits {
  static const int breathMin = 2;
  static const int breathMax = 12;
  static const int holdMin = 1;
  static const int holdMax = 6;
  static const int boxMin = 2;
  static const int boxMax = 6;
  static const int minutesMin = 1;
  static const int minutesMax = 60;
  static const List<int> presetMinutes = [1, 3, 5, 10];
}

@immutable
class PhaseSpec {
  const PhaseSpec(this.kind, this.duration);

  final PhaseKind kind;
  final Duration duration;

  @override
  bool operator ==(Object other) =>
      other is PhaseSpec && other.kind == kind && other.duration == duration;

  @override
  int get hashCode => Object.hash(kind, duration);

  @override
  String toString() => 'PhaseSpec(${kind.name}, ${duration.inMilliseconds}ms)';
}

/// Ошибка некорректного ритма.
class InvalidRhythmException implements Exception {
  InvalidRhythmException(this.errors);
  final List<String> errors;
  @override
  String toString() => 'InvalidRhythmException: ${errors.join('; ')}';
}

/// Последовательность фаз одного цикла. Всегда содержит вдох и выдох
/// с положительной длительностью; задержки необязательны.
@immutable
class BreathingPattern {
  const BreathingPattern._(this.phases);

  /// Создаёт ритм, проверяя корректность. Фазы с нулевой длительностью
  /// (выключенные задержки) нужно просто не передавать.
  factory BreathingPattern(List<PhaseSpec> phases) {
    final errors = <String>[];
    if (!phases.any((p) => p.kind == PhaseKind.inhale)) {
      errors.add('В цикле должен быть вдох.');
    }
    if (!phases.any((p) => p.kind == PhaseKind.exhale)) {
      errors.add('В цикле должен быть выдох.');
    }
    for (final p in phases) {
      if (p.duration <= Duration.zero) {
        errors.add(
          'Длительность фазы «${p.kind.fullName}» должна быть больше нуля.',
        );
      }
    }
    // Порядок фаз фиксирован: вдох → задержка → выдох → задержка.
    for (var i = 1; i < phases.length; i++) {
      if (phases[i].kind.index <= phases[i - 1].kind.index) {
        errors.add('Нарушен порядок фаз.');
        break;
      }
    }
    if (errors.isNotEmpty) throw InvalidRhythmException(errors);
    return BreathingPattern._(List.unmodifiable(phases));
  }

  final List<PhaseSpec> phases;

  Duration get cycle =>
      phases.fold(Duration.zero, (sum, p) => sum + p.duration);

  /// Смещение конца выдоха от начала цикла.
  Duration get exhaleEndOffset {
    var acc = Duration.zero;
    for (final p in phases) {
      acc += p.duration;
      if (p.kind == PhaseKind.exhale) return acc;
    }
    return acc;
  }

  /// Все четыре фазы присутствуют — показываем квадрат.
  bool get isFourPhase => phases.length == 4;

  String describe() {
    return phases
        .map((p) {
          final s = p.duration.inMilliseconds / 1000;
          final secs = s == s.roundToDouble()
              ? s.round().toString()
              : s.toStringAsFixed(1);
          final name = p.kind.isHold ? 'задержка' : p.kind.title.toLowerCase();
          return '$name $secs с';
        })
        .join(' · ')
        .replaceFirstMapped(RegExp(r'^.'), (m) => m[0]!.toUpperCase());
  }

  @override
  bool operator ==(Object other) =>
      other is BreathingPattern && listEquals(other.phases, phases);

  @override
  int get hashCode => Object.hashAll(phases);
}

/// Настройки ритма, которые редактирует пользователь (в целых секундах).
@immutable
class RhythmSettings {
  const RhythmSettings({
    required this.mode,
    required this.simpleInhale,
    required this.simpleExhale,
    required this.boxSide,
    required this.customInhale,
    required this.customHoldIn,
    required this.customHoldInOn,
    required this.customExhale,
    required this.customHoldOut,
    required this.customHoldOutOn,
    required this.minutes,
  });

  /// Мягкий пример для начала. Это не рекомендация — значения легко
  /// изменить под себя.
  static const RhythmSettings defaults = RhythmSettings(
    mode: BreathingMode.noHolds,
    simpleInhale: 4,
    simpleExhale: 6,
    boxSide: 4,
    customInhale: 4,
    customHoldIn: 2,
    customHoldInOn: false,
    customExhale: 6,
    customHoldOut: 2,
    customHoldOutOn: false,
    minutes: 5,
  );

  final BreathingMode mode;
  final int simpleInhale;
  final int simpleExhale;
  final int boxSide;
  final int customInhale;
  final int customHoldIn;
  final bool customHoldInOn;
  final int customExhale;
  final int customHoldOut;
  final bool customHoldOutOn;
  final int minutes;

  RhythmSettings copyWith({
    BreathingMode? mode,
    int? simpleInhale,
    int? simpleExhale,
    int? boxSide,
    int? customInhale,
    int? customHoldIn,
    bool? customHoldInOn,
    int? customExhale,
    int? customHoldOut,
    bool? customHoldOutOn,
    int? minutes,
  }) {
    return RhythmSettings(
      mode: mode ?? this.mode,
      simpleInhale: simpleInhale ?? this.simpleInhale,
      simpleExhale: simpleExhale ?? this.simpleExhale,
      boxSide: boxSide ?? this.boxSide,
      customInhale: customInhale ?? this.customInhale,
      customHoldIn: customHoldIn ?? this.customHoldIn,
      customHoldInOn: customHoldInOn ?? this.customHoldInOn,
      customExhale: customExhale ?? this.customExhale,
      customHoldOut: customHoldOut ?? this.customHoldOut,
      customHoldOutOn: customHoldOutOn ?? this.customHoldOutOn,
      minutes: minutes ?? this.minutes,
    );
  }

  /// Сбрасывает ритм текущего режима к примеру, сохраняя режим и время.
  RhythmSettings resetCurrentMode() {
    const d = defaults;
    return switch (mode) {
      BreathingMode.noHolds => copyWith(
        simpleInhale: d.simpleInhale,
        simpleExhale: d.simpleExhale,
      ),
      BreathingMode.box => copyWith(boxSide: d.boxSide),
      BreathingMode.custom => copyWith(
        customInhale: d.customInhale,
        customHoldIn: d.customHoldIn,
        customHoldInOn: d.customHoldInOn,
        customExhale: d.customExhale,
        customHoldOut: d.customHoldOut,
        customHoldOutOn: d.customHoldOutOn,
      ),
    };
  }

  /// Проверяет значения и возвращает список понятных сообщений об ошибках.
  List<String> validate() {
    final errors = <String>[];
    void range(int v, int min, int max, String label) {
      if (v < min || v > max) {
        errors.add('$label: допустимо от $min до $max с.');
      }
    }

    switch (mode) {
      case BreathingMode.noHolds:
        range(
          simpleInhale,
          RhythmLimits.breathMin,
          RhythmLimits.breathMax,
          'Вдох',
        );
        range(
          simpleExhale,
          RhythmLimits.breathMin,
          RhythmLimits.breathMax,
          'Выдох',
        );
      case BreathingMode.box:
        range(
          boxSide,
          RhythmLimits.boxMin,
          RhythmLimits.boxMax,
          'Сторона квадрата',
        );
      case BreathingMode.custom:
        range(
          customInhale,
          RhythmLimits.breathMin,
          RhythmLimits.breathMax,
          'Вдох',
        );
        range(
          customExhale,
          RhythmLimits.breathMin,
          RhythmLimits.breathMax,
          'Выдох',
        );
        if (customHoldInOn) {
          range(
            customHoldIn,
            RhythmLimits.holdMin,
            RhythmLimits.holdMax,
            'Задержка после вдоха',
          );
        }
        if (customHoldOutOn) {
          range(
            customHoldOut,
            RhythmLimits.holdMin,
            RhythmLimits.holdMax,
            'Задержка после выдоха',
          );
        }
    }
    final minutesError = validateMinutes(minutes);
    if (minutesError != null) errors.add(minutesError);
    return errors;
  }

  bool get isValid => validate().isEmpty;

  /// Строит ритм. Бросает [InvalidRhythmException], если значения некорректны.
  BreathingPattern toPattern() {
    final errors = validate();
    if (errors.isNotEmpty) throw InvalidRhythmException(errors);
    Duration s(int v) => Duration(seconds: v);
    return switch (mode) {
      BreathingMode.noHolds => BreathingPattern([
        PhaseSpec(PhaseKind.inhale, s(simpleInhale)),
        PhaseSpec(PhaseKind.exhale, s(simpleExhale)),
      ]),
      BreathingMode.box => BreathingPattern([
        PhaseSpec(PhaseKind.inhale, s(boxSide)),
        PhaseSpec(PhaseKind.holdAfterInhale, s(boxSide)),
        PhaseSpec(PhaseKind.exhale, s(boxSide)),
        PhaseSpec(PhaseKind.holdAfterExhale, s(boxSide)),
      ]),
      BreathingMode.custom => BreathingPattern([
        PhaseSpec(PhaseKind.inhale, s(customInhale)),
        if (customHoldInOn)
          PhaseSpec(PhaseKind.holdAfterInhale, s(customHoldIn)),
        PhaseSpec(PhaseKind.exhale, s(customExhale)),
        if (customHoldOutOn)
          PhaseSpec(PhaseKind.holdAfterExhale, s(customHoldOut)),
      ]),
    };
  }

  Duration get plannedDuration => Duration(minutes: minutes);

  Map<String, Object?> toJson() => {
    'mode': mode.name,
    'simpleInhale': simpleInhale,
    'simpleExhale': simpleExhale,
    'boxSide': boxSide,
    'customInhale': customInhale,
    'customHoldIn': customHoldIn,
    'customHoldInOn': customHoldInOn,
    'customExhale': customExhale,
    'customHoldOut': customHoldOut,
    'customHoldOutOn': customHoldOutOn,
    'minutes': minutes,
  };

  /// Читает сохранённые настройки. Повреждённые или выходящие за границы
  /// значения заменяются значениями по умолчанию, чтобы приложение
  /// никогда не стартовало с некорректным ритмом.
  static RhythmSettings fromJson(Object? json) {
    const d = defaults;
    if (json is! Map) return d;
    int pick(String key, int fallback, int min, int max) {
      final v = json[key];
      if (v is int && v >= min && v <= max) return v;
      return fallback;
    }

    bool flag(String key, bool fallback) {
      final v = json[key];
      return v is bool ? v : fallback;
    }

    final modeName = json['mode'];
    final mode =
        BreathingMode.values.where((m) => m.name == modeName).firstOrNull ??
        d.mode;

    return RhythmSettings(
      mode: mode,
      simpleInhale: pick(
        'simpleInhale',
        d.simpleInhale,
        RhythmLimits.breathMin,
        RhythmLimits.breathMax,
      ),
      simpleExhale: pick(
        'simpleExhale',
        d.simpleExhale,
        RhythmLimits.breathMin,
        RhythmLimits.breathMax,
      ),
      boxSide: pick(
        'boxSide',
        d.boxSide,
        RhythmLimits.boxMin,
        RhythmLimits.boxMax,
      ),
      customInhale: pick(
        'customInhale',
        d.customInhale,
        RhythmLimits.breathMin,
        RhythmLimits.breathMax,
      ),
      customHoldIn: pick(
        'customHoldIn',
        d.customHoldIn,
        RhythmLimits.holdMin,
        RhythmLimits.holdMax,
      ),
      customHoldInOn: flag('customHoldInOn', d.customHoldInOn),
      customExhale: pick(
        'customExhale',
        d.customExhale,
        RhythmLimits.breathMin,
        RhythmLimits.breathMax,
      ),
      customHoldOut: pick(
        'customHoldOut',
        d.customHoldOut,
        RhythmLimits.holdMin,
        RhythmLimits.holdMax,
      ),
      customHoldOutOn: flag('customHoldOutOn', d.customHoldOutOn),
      minutes: pick(
        'minutes',
        d.minutes,
        RhythmLimits.minutesMin,
        RhythmLimits.minutesMax,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RhythmSettings &&
      other.mode == mode &&
      other.simpleInhale == simpleInhale &&
      other.simpleExhale == simpleExhale &&
      other.boxSide == boxSide &&
      other.customInhale == customInhale &&
      other.customHoldIn == customHoldIn &&
      other.customHoldInOn == customHoldInOn &&
      other.customExhale == customExhale &&
      other.customHoldOut == customHoldOut &&
      other.customHoldOutOn == customHoldOutOn &&
      other.minutes == minutes;

  @override
  int get hashCode => Object.hash(
    mode,
    simpleInhale,
    simpleExhale,
    boxSide,
    customInhale,
    customHoldIn,
    customHoldInOn,
    customExhale,
    customHoldOut,
    customHoldOutOn,
    minutes,
  );
}

/// Проверка общей длительности занятия в минутах.
String? validateMinutes(int minutes) {
  if (minutes < RhythmLimits.minutesMin || minutes > RhythmLimits.minutesMax) {
    return 'Длительность занятия: от ${RhythmLimits.minutesMin} '
        'до ${RhythmLimits.minutesMax} минут.';
  }
  return null;
}

/// Разбирает ввод «своего» времени. Возвращает либо значение, либо ошибку.
({int? value, String? error}) parseMinutesInput(String input) {
  final text = input.trim();
  if (text.isEmpty) return (value: null, error: 'Введите число минут.');
  final value = int.tryParse(text);
  if (value == null) {
    return (value: null, error: 'Введите целое число минут, например 7.');
  }
  final err = validateMinutes(value);
  if (err != null) return (value: null, error: err);
  return (value: value, error: null);
}
