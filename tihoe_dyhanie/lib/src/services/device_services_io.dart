import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'device_services.dart';

DeviceServices createDeviceServices() => Platform.isAndroid || Platform.isWindows
    ? ChannelDeviceServices()
    : NoDeviceServices();

/// Android и Windows: вызовы в нативный код через MethodChannel.
///
/// * Android (MainActivity.kt): экран удерживается флагом окна
///   FLAG_KEEP_SCREEN_ON (без разрешений), вибрация — через системный
///   Vibrator (обычное разрешение VIBRATE, выдаётся при установке без запроса).
/// * Windows (windows/runner/flutter_window.cpp): экран удерживается через
///   SetThreadExecutionState, вибрации нет.
class ChannelDeviceServices implements DeviceServices {
  static const _channel = MethodChannel('tihoe/device');

  bool _hasVibrator = false;
  KeepAwakeSupport _keepAwake = KeepAwakeSupport.unknown;
  String? _keepAwakeNote;

  @override
  Future<void> init() async {
    try {
      final caps = await _channel.invokeMapMethod<String, Object?>(
        'capabilities',
      );
      _hasVibrator = caps?['hasVibrator'] == true;
      _keepAwake = KeepAwakeSupport.supported;
    } catch (e) {
      debugPrint('device capabilities: $e');
      _hasVibrator = false;
      _keepAwake = KeepAwakeSupport.unsupported;
      _keepAwakeNote =
          'Не удалось обратиться к системе — экран может погаснуть.';
    }
  }

  @override
  bool get vibrationAvailable => _hasVibrator;

  @override
  String? get vibrationNote =>
      _hasVibrator ? null : 'На этом устройстве нет вибромотора.';

  @override
  Future<void> vibrate(int milliseconds) async {
    if (!_hasVibrator) return;
    try {
      await _channel.invokeMethod<void>('vibrate', {'ms': milliseconds});
    } catch (e) {
      debugPrint('vibrate: $e');
    }
  }

  @override
  KeepAwakeSupport get keepAwakeSupport => _keepAwake;

  @override
  String? get keepAwakeNote => _keepAwakeNote;

  @override
  Future<bool> setKeepScreenOn(bool on) async {
    try {
      await _channel.invokeMethod<void>('keepScreenOn', {'on': on});
      return true;
    } catch (e) {
      debugPrint('keepScreenOn: $e');
      _keepAwake = KeepAwakeSupport.unsupported;
      _keepAwakeNote =
          'Не удалось удержать экран включённым — он может погаснуть.';
      return false;
    }
  }
}
