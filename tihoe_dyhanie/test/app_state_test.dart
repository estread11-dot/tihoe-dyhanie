import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tihoe_dyhanie/src/data/app_state.dart';
import 'package:tihoe_dyhanie/src/data/key_value_store.dart';
import 'package:tihoe_dyhanie/src/model/app_settings.dart';
import 'package:tihoe_dyhanie/src/model/rhythm.dart';

HistoryEntry entry(int i) => HistoryEntry(
  startedAt: DateTime(2026, 11, 15, 10, i),
  activeSeconds: 60 + i,
  completedCycles: i,
  modeTitle: 'Квадратное дыхание',
  rhythmText: 'Вдох 4 с',
  reachedPlannedEnd: true,
);

void main() {
  test(
    'настройки и последний режим восстанавливаются после перезапуска',
    () async {
      final store = MemoryStore();
      final a = AppState(store);
      await a.updateSettings(
        a.settings.copyWith(
          theme: ThemePreference.dark,
          visualization: VisualizationKind.circle,
          reduceMotion: true,
          soundOn: true,
          volume: 0.3,
          vibrationOn: true,
          keepScreenOn: false,
        ),
      );
      final rhythm = RhythmSettings.defaults.copyWith(
        mode: BreathingMode.box,
        boxSide: 5,
        minutes: 10,
      );
      await a.updateRhythm(rhythm);

      final b = AppState(store);
      expect(b.settings.theme, ThemePreference.dark);
      expect(b.settings.visualization, VisualizationKind.circle);
      expect(b.settings.reduceMotion, isTrue);
      expect(b.settings.soundOn, isTrue);
      expect(b.settings.volume, 0.3);
      expect(b.settings.vibrationOn, isTrue);
      expect(b.settings.keepScreenOn, isFalse);
      expect(b.rhythm, rhythm);
    },
  );

  test('без «запоминать режим» ритм не сохраняется', () async {
    final store = MemoryStore();
    final a = AppState(store);
    await a.updateRhythm(RhythmSettings.defaults.copyWith(minutes: 10));
    expect(store.data.containsKey(AppState.rhythmKey), isTrue);
    await a.updateSettings(a.settings.copyWith(rememberLastMode: false));
    expect(store.data.containsKey(AppState.rhythmKey), isFalse);
    await a.updateRhythm(RhythmSettings.defaults.copyWith(minutes: 3));
    expect(store.data.containsKey(AppState.rhythmKey), isFalse);

    final b = AppState(store);
    expect(b.settings.rememberLastMode, isFalse);
    expect(b.rhythm, RhythmSettings.defaults);
  });

  test('история: новые сверху, не больше 30 записей, очистка', () async {
    final store = MemoryStore();
    final a = AppState(store);
    for (var i = 0; i < 35; i++) {
      await a.addHistory(entry(i));
    }
    expect(a.history.length, AppState.maxHistory);
    expect(a.history.first.completedCycles, 34);

    final b = AppState(store);
    expect(b.history.length, AppState.maxHistory);
    expect(b.history.first.activeSeconds, 94);

    await b.clearHistory();
    expect(b.history, isEmpty);
    expect(AppState(store).history, isEmpty);
  });

  test('повреждённые данные не ломают запуск', () {
    final store = MemoryStore({
      AppState.settingsKey: '{not json',
      AppState.rhythmKey: '[1,2,3]',
      AppState.historyKey: '[{"startedAt": "вчера"}, 5, null]',
    });
    final a = AppState(store);
    expect(a.settings, AppSettings.defaults);
    expect(a.rhythm, RhythmSettings.defaults);
    expect(a.history, isEmpty);
  });

  test('новое оформление: существующая установка один раз переходит на '
      'светлую тему, остальные настройки сохраняются', () async {
    final old = AppSettings.defaults.copyWith(
      theme: ThemePreference.dark,
      visualization: VisualizationKind.circle,
      soundOn: true,
      volume: 0.4,
      vibrationOn: true,
    );
    final store = MemoryStore({
      AppState.settingsKey: jsonEncode(old.toJson()),
      AppState.rhythmKey: jsonEncode(
        RhythmSettings.defaults.copyWith(mode: BreathingMode.box).toJson(),
      ),
    });
    final a = AppState(store);
    expect(a.settings.theme, ThemePreference.light);
    expect(a.settings.visualization, VisualizationKind.circle);
    expect(a.settings.soundOn, isTrue);
    expect(a.settings.volume, 0.4);
    expect(a.settings.vibrationOn, isTrue);
    expect(a.rhythm.mode, BreathingMode.box);
    await Future<void>.delayed(Duration.zero);
    expect(store.data[AppState.versionKey], '${AppState.currentVersion}');

    // Осознанный выбор тёмной темы после перехода сохраняется.
    await a.updateSettings(a.settings.copyWith(theme: ThemePreference.dark));
    expect(AppState(store).settings.theme, ThemePreference.dark);
  });

  test('первый запуск: светлая тема независимо от системной', () async {
    final store = MemoryStore();
    final a = AppState(store);
    expect(a.settings.theme, ThemePreference.light);
    await Future<void>.delayed(Duration.zero);
    expect(store.data[AppState.versionKey], '${AppState.currentVersion}');
  });

  test('по умолчанию звук и вибрация выключены, визуализация — лёгкие', () {
    const d = AppSettings.defaults;
    expect(d.theme, ThemePreference.light);
    expect(d.soundOn, isFalse);
    expect(d.vibrationOn, isFalse);
    expect(d.visualization, VisualizationKind.lungs);
    expect(d.reduceMotion, isFalse);
    expect(d.rememberLastMode, isTrue);
  });
}
