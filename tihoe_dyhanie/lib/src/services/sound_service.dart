import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../model/session_controller.dart';

/// Короткие мягкие звуки смены фаз.
abstract class SoundService {
  Future<void> play(SessionCue cue, double volume);

  /// Последняя ошибка воспроизведения (например, браузер заблокировал
  /// звук). null — ошибок не было.
  ValueListenable<String?> get issue;

  Future<void> dispose();
}

class SilentSoundService implements SoundService {
  final List<SessionCue> played = [];
  final ValueNotifier<String?> _issue = ValueNotifier(null);

  @override
  Future<void> play(SessionCue cue, double volume) async => played.add(cue);

  @override
  ValueListenable<String?> get issue => _issue;

  @override
  Future<void> dispose() async {}
}

/// Воспроизведение через audioplayers. Плееры создаются лениво — только
/// когда звук действительно нужен.
class AudioPlayersSoundService implements SoundService {
  final Map<String, AudioPlayer> _players = {};
  final ValueNotifier<String?> _issue = ValueNotifier(null);
  Future<void>? _globalInit;

  static String _asset(SessionCue cue) => switch (cue) {
    SessionCue.inhale => 'sounds/inhale.wav',
    SessionCue.exhale => 'sounds/exhale.wav',
    SessionCue.holdAfterInhale ||
    SessionCue.holdAfterExhale => 'sounds/hold.wav',
    SessionCue.finish => 'sounds/finish.wav',
  };

  Future<void> _initGlobal() {
    return _globalInit ??= () async {
      try {
        // Не перехватываем аудиофокус: музыка пользователя продолжит играть.
        await AudioPlayer.global.setAudioContext(
          AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
              .build(),
        );
      } catch (e) {
        debugPrint('audio context: $e');
      }
    }();
  }

  Future<AudioPlayer> _player(String asset) async {
    final existing = _players[asset];
    if (existing != null) return existing;
    await _initGlobal();
    final p = AudioPlayer(playerId: 'cue_${asset.hashCode}');
    await p.setReleaseMode(ReleaseMode.stop);
    if (!kIsWeb) await p.setPlayerMode(PlayerMode.lowLatency);
    await p.setSource(AssetSource(asset));
    _players[asset] = p;
    return p;
  }

  @override
  Future<void> play(SessionCue cue, double volume) async {
    if (volume <= 0) return;
    try {
      final p = await _player(_asset(cue));
      await p.stop();
      await p.setVolume(volume.clamp(0.0, 1.0));
      await p.resume();
      if (_issue.value != null) _issue.value = null;
    } catch (e) {
      debugPrint('sound: $e');
      _issue.value = kIsWeb
          ? 'Браузер не дал воспроизвести звук. Обычно помогает нажать на '
                'страницу или кнопку «Проверить звук» в настройках.'
          : 'Не удалось воспроизвести звук.';
    }
  }

  @override
  ValueListenable<String?> get issue => _issue;

  @override
  Future<void> dispose() async {
    for (final p in _players.values) {
      await p.dispose();
    }
    _players.clear();
  }
}
