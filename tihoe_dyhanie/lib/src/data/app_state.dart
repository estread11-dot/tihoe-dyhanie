import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../model/app_settings.dart';
import '../model/rhythm.dart';
import 'key_value_store.dart';

/// Состояние приложения: настройки, последний ритм и история.
/// Всё хранится только локально.
class AppState extends ChangeNotifier {
  AppState(this._store, {this.persistentStorage = true}) {
    _load();
  }

  static const settingsKey = 'settings_v1';
  static const rhythmKey = 'rhythm_v1';
  static const historyKey = 'history_v1';
  static const versionKey = 'settings_version';
  static const maxHistory = 30;

  /// 2 — новое светлое оформление: при первом запуске новой версии тема
  /// один раз переключается на светлую, остальные настройки сохраняются.
  static const currentVersion = 2;

  final KeyValueStore _store;

  /// false — хранилище недоступно, настройки живут только до закрытия.
  final bool persistentStorage;

  AppSettings _settings = AppSettings.defaults;
  RhythmSettings _rhythm = RhythmSettings.defaults;
  List<HistoryEntry> _history = const [];

  AppSettings get settings => _settings;
  RhythmSettings get rhythm => _rhythm;
  List<HistoryEntry> get history => _history;

  void _load() {
    final rawSettings = _store.getString(settingsKey);
    _settings = AppSettings.fromJson(_decode(rawSettings));
    final version = int.tryParse(_store.getString(versionKey) ?? '') ?? 1;
    if (version < currentVersion) {
      if (rawSettings != null) {
        _settings = _settings.copyWith(theme: ThemePreference.light);
        _safe(
          () => _store.setString(settingsKey, jsonEncode(_settings.toJson())),
        );
      }
      _safe(() => _store.setString(versionKey, '$currentVersion'));
    }
    if (_settings.rememberLastMode) {
      _rhythm = RhythmSettings.fromJson(_decode(_store.getString(rhythmKey)));
    }
    final rawHistory = _decode(_store.getString(historyKey));
    if (rawHistory is List) {
      _history = rawHistory
          .map(HistoryEntry.fromJson)
          .whereType<HistoryEntry>()
          .take(maxHistory)
          .toList(growable: false);
    }
  }

  static Object? _decode(String? raw) {
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null; // повреждённые данные — используем значения по умолчанию
    }
  }

  Future<void> updateSettings(AppSettings value) async {
    if (value == _settings) return;
    final rememberChanged =
        value.rememberLastMode != _settings.rememberLastMode;
    _settings = value;
    notifyListeners();
    await _safe(
      () => _store.setString(settingsKey, jsonEncode(value.toJson())),
    );
    if (rememberChanged) {
      if (value.rememberLastMode) {
        await _saveRhythm();
      } else {
        await _safe(() => _store.remove(rhythmKey));
      }
    }
  }

  Future<void> updateRhythm(RhythmSettings value) async {
    if (value == _rhythm) return;
    _rhythm = value;
    notifyListeners();
    await _saveRhythm();
  }

  Future<void> _saveRhythm() async {
    if (!_settings.rememberLastMode) return;
    await _safe(
      () => _store.setString(rhythmKey, jsonEncode(_rhythm.toJson())),
    );
  }

  Future<void> addHistory(HistoryEntry entry) async {
    _history = [entry, ..._history].take(maxHistory).toList(growable: false);
    notifyListeners();
    await _saveHistory();
  }

  Future<void> clearHistory() async {
    _history = const [];
    notifyListeners();
    await _safe(() => _store.remove(historyKey));
  }

  Future<void> _saveHistory() => _safe(
    () => _store.setString(
      historyKey,
      jsonEncode(_history.map((e) => e.toJson()).toList()),
    ),
  );

  Future<void> _safe(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Не удалось сохранить данные: $e');
    }
  }
}
