import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../model/session_controller.dart';
import 'device_services.dart';
import 'sound_service.dart';

/// Зависимости приложения. Подменяются в тестах.
class AppServices {
  AppServices({
    required this.state,
    required this.sound,
    required this.device,
    MonotonicClock Function()? clockFactory,
  }) : clockFactory = clockFactory ?? StopwatchClock.new;

  final AppState state;
  final SoundService sound;
  final DeviceServices device;
  final MonotonicClock Function() clockFactory;

  /// Сигнал начала фазы: звук и/или вибрация по настройкам.
  void playCue(SessionCue cue) {
    final s = state.settings;
    if (s.soundOn) sound.play(cue, s.volume);
    if (s.vibrationOn && device.vibrationAvailable) {
      device.vibrate(switch (cue) {
        SessionCue.inhale || SessionCue.exhale => 60,
        SessionCue.holdAfterInhale || SessionCue.holdAfterExhale => 30,
        SessionCue.finish => 120,
      });
    }
  }

  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppServicesScope>()!.services;

  /// Без подписки на изменения (можно вызывать из initState).
  static AppServices read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppServicesScope>()!.services;
}

class AppServicesScope extends InheritedWidget {
  const AppServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final AppServices services;

  @override
  bool updateShouldNotify(AppServicesScope oldWidget) =>
      services != oldWidget.services;
}
