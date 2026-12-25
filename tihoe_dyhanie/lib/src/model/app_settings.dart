import 'package:flutter/foundation.dart';

/// Порядок — как в настройках: светлая тема по умолчанию, тёмная и
/// системная — только по осознанному выбору.
enum ThemePreference {
  light,
  dark,
  system;

  String get title => switch (this) {
    ThemePreference.system => 'Как в системе',
    ThemePreference.light => 'Светлая',
    ThemePreference.dark => 'Тёмная',
  };
}

enum VisualizationKind {
  lungs,
  circle,
  none;

  String get title => switch (this) {
    VisualizationKind.lungs => 'Лёгкие',
    VisualizationKind.circle => 'Круг',
    VisualizationKind.none => 'Без анимации',
  };

  String get description => switch (this) {
    VisualizationKind.lungs => 'Стилизованные лёгкие и диафрагма',
    VisualizationKind.circle => 'Минималистичный круг',
    VisualizationKind.none => 'Неподвижная иллюстрация, текст фазы и таймер',
  };
}

@immutable
class AppSettings {
  const AppSettings({
    required this.theme,
    required this.visualization,
    required this.reduceMotion,
    required this.soundOn,
    required this.volume,
    required this.vibrationOn,
    required this.keepScreenOn,
    required this.rememberLastMode,
  });

  /// Светлая тема включена по умолчанию независимо от темы устройства.
  /// Звук и вибрация по умолчанию выключены: пользователь включает их сам.
  static const AppSettings defaults = AppSettings(
    theme: ThemePreference.light,
    visualization: VisualizationKind.lungs,
    reduceMotion: false,
    soundOn: false,
    volume: 0.6,
    vibrationOn: false,
    keepScreenOn: true,
    rememberLastMode: true,
  );

  final ThemePreference theme;
  final VisualizationKind visualization;
  final bool reduceMotion;
  final bool soundOn;

  /// Громкость 0..1.
  final double volume;
  final bool vibrationOn;
  final bool keepScreenOn;
  final bool rememberLastMode;

  AppSettings copyWith({
    ThemePreference? theme,
    VisualizationKind? visualization,
    bool? reduceMotion,
    bool? soundOn,
    double? volume,
    bool? vibrationOn,
    bool? keepScreenOn,
    bool? rememberLastMode,
  }) {
    return AppSettings(
      theme: theme ?? this.theme,
      visualization: visualization ?? this.visualization,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      soundOn: soundOn ?? this.soundOn,
      volume: volume ?? this.volume,
      vibrationOn: vibrationOn ?? this.vibrationOn,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      rememberLastMode: rememberLastMode ?? this.rememberLastMode,
    );
  }

  Map<String, Object?> toJson() => {
    'theme': theme.name,
    'visualization': visualization.name,
    'reduceMotion': reduceMotion,
    'soundOn': soundOn,
    'volume': volume,
    'vibrationOn': vibrationOn,
    'keepScreenOn': keepScreenOn,
    'rememberLastMode': rememberLastMode,
  };

  static AppSettings fromJson(Object? json) {
    const d = defaults;
    if (json is! Map) return d;
    T pickEnum<T extends Enum>(List<T> values, String key, T fallback) =>
        values.where((v) => v.name == json[key]).firstOrNull ?? fallback;
    bool flag(String key, bool fallback) {
      final v = json[key];
      return v is bool ? v : fallback;
    }

    final rawVolume = json['volume'];
    final volume = rawVolume is num && rawVolume >= 0 && rawVolume <= 1
        ? rawVolume.toDouble()
        : d.volume;
    return AppSettings(
      theme: pickEnum(ThemePreference.values, 'theme', d.theme),
      visualization: pickEnum(
        VisualizationKind.values,
        'visualization',
        d.visualization,
      ),
      reduceMotion: flag('reduceMotion', d.reduceMotion),
      soundOn: flag('soundOn', d.soundOn),
      volume: volume,
      vibrationOn: flag('vibrationOn', d.vibrationOn),
      keepScreenOn: flag('keepScreenOn', d.keepScreenOn),
      rememberLastMode: flag('rememberLastMode', d.rememberLastMode),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.theme == theme &&
      other.visualization == visualization &&
      other.reduceMotion == reduceMotion &&
      other.soundOn == soundOn &&
      other.volume == volume &&
      other.vibrationOn == vibrationOn &&
      other.keepScreenOn == keepScreenOn &&
      other.rememberLastMode == rememberLastMode;

  @override
  int get hashCode => Object.hash(
    theme,
    visualization,
    reduceMotion,
    soundOn,
    volume,
    vibrationOn,
    keepScreenOn,
    rememberLastMode,
  );
}

/// Запись истории занятий (хранится только на устройстве).
@immutable
class HistoryEntry {
  const HistoryEntry({
    required this.startedAt,
    required this.activeSeconds,
    required this.completedCycles,
    required this.modeTitle,
    required this.rhythmText,
    required this.reachedPlannedEnd,
  });

  final DateTime startedAt;
  final int activeSeconds;
  final int completedCycles;
  final String modeTitle;
  final String rhythmText;
  final bool reachedPlannedEnd;

  Map<String, Object?> toJson() => {
    'startedAt': startedAt.toIso8601String(),
    'activeSeconds': activeSeconds,
    'completedCycles': completedCycles,
    'modeTitle': modeTitle,
    'rhythmText': rhythmText,
    'reachedPlannedEnd': reachedPlannedEnd,
  };

  static HistoryEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final started = DateTime.tryParse('${json['startedAt']}');
    final secs = json['activeSeconds'];
    final cycles = json['completedCycles'];
    if (started == null || secs is! int || cycles is! int || secs < 0) {
      return null;
    }
    return HistoryEntry(
      startedAt: started,
      activeSeconds: secs,
      completedCycles: cycles < 0 ? 0 : cycles,
      modeTitle: json['modeTitle'] is String ? json['modeTitle'] as String : '',
      rhythmText: json['rhythmText'] is String
          ? json['rhythmText'] as String
          : '',
      reachedPlannedEnd: json['reachedPlannedEnd'] == true,
    );
  }
}
