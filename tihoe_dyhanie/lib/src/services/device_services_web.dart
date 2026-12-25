import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'device_services.dart';

DeviceServices createDeviceServices() => WebDeviceServices();

/// Браузер: Screen Wake Lock API и Vibration API, если они есть.
///
/// Ограничения:
/// * Wake Lock работает только в защищённом контексте (https или localhost)
///   и только пока вкладка видима; браузер сам снимает блокировку при
///   скрытии вкладки.
/// * Vibration API есть в основном в мобильных браузерах на Android.
///   На ПК вибромотора нет, а Safari и Firefox API не поддерживают,
///   поэтому вибрацию на ПК не предлагаем.
class WebDeviceServices implements DeviceServices {
  web.WakeLockSentinel? _sentinel;
  bool _vibration = false;
  KeepAwakeSupport _keepAwake = KeepAwakeSupport.unknown;
  String? _keepAwakeNote;

  @override
  Future<void> init() async {
    final nav = web.window.navigator;
    try {
      _vibration = (nav as JSObject).has('vibrate') && nav.maxTouchPoints > 0;
    } catch (_) {
      _vibration = false;
    }
    try {
      final hasWakeLock = (nav as JSObject).has('wakeLock');
      if (!web.window.isSecureContext) {
        _keepAwake = KeepAwakeSupport.unsupported;
        _keepAwakeNote =
            'Страница открыта не по https, поэтому браузер не '
            'разрешает удерживать экран. Экран может погаснуть.';
      } else if (!hasWakeLock) {
        _keepAwake = KeepAwakeSupport.unsupported;
        _keepAwakeNote =
            'Этот браузер не умеет удерживать экран включённым. '
            'Экран может погаснуть по настройкам системы.';
      } else {
        _keepAwake = KeepAwakeSupport.supported;
      }
    } catch (_) {
      _keepAwake = KeepAwakeSupport.unsupported;
    }
  }

  @override
  bool get vibrationAvailable => _vibration;

  @override
  String? get vibrationNote => _vibration
      ? 'В браузере вибрация работает не везде — зависит от браузера и устройства.'
      : 'В браузере на компьютере вибрация недоступна. Она работает в Android-приложении.';

  @override
  Future<void> vibrate(int milliseconds) async {
    if (!_vibration) return;
    try {
      web.window.navigator.vibrate(milliseconds.toJS);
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
    if (_keepAwake != KeepAwakeSupport.supported) return false;
    try {
      if (on) {
        if (_sentinel != null && !_sentinel!.released) return true;
        _sentinel = await web.window.navigator.wakeLock
            .request('screen')
            .toDart;
        return true;
      } else {
        final s = _sentinel;
        _sentinel = null;
        if (s != null && !s.released) await s.release().toDart;
        return true;
      }
    } catch (e) {
      // Например, NotAllowedError при скрытой вкладке или режиме экономии.
      debugPrint('wakeLock: $e');
      _keepAwakeNote =
          'Браузер отклонил запрос удерживать экран. '
          'Экран может погаснуть.';
      return false;
    }
  }
}
