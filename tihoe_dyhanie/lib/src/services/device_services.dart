import 'device_services_stub.dart'
    if (dart.library.js_interop) 'device_services_web.dart'
    if (dart.library.io) 'device_services_io.dart'
    as impl;

/// Возможность удерживать экран включённым.
enum KeepAwakeSupport { unknown, supported, unsupported }

/// Платформенные возможности: вибрация и удержание экрана.
/// Реализации честно сообщают, если возможность недоступна.
abstract class DeviceServices {
  factory DeviceServices.platform() => impl.createDeviceServices();

  Future<void> init();

  /// Есть ли на устройстве вибрация, доступная приложению.
  bool get vibrationAvailable;

  /// Пояснение, почему вибрация недоступна (или null).
  String? get vibrationNote;

  Future<void> vibrate(int milliseconds);

  KeepAwakeSupport get keepAwakeSupport;

  /// Пояснение, если удерживать экран не удалось.
  String? get keepAwakeNote;

  /// Возвращает true, если запрос выполнен успешно.
  Future<bool> setKeepScreenOn(bool on);
}

/// Реализация без возможностей — для тестов и неподдерживаемых платформ.
class NoDeviceServices implements DeviceServices {
  NoDeviceServices({this.vibrationAvailable = false});

  @override
  final bool vibrationAvailable;

  final List<int> vibrations = [];
  final List<bool> keepAwakeCalls = [];

  @override
  Future<void> init() async {}

  @override
  String? get vibrationNote =>
      vibrationAvailable ? null : 'Вибрация недоступна на этом устройстве.';

  @override
  Future<void> vibrate(int milliseconds) async => vibrations.add(milliseconds);

  @override
  KeepAwakeSupport get keepAwakeSupport => KeepAwakeSupport.unsupported;

  @override
  String? get keepAwakeNote => null;

  @override
  Future<bool> setKeepScreenOn(bool on) async {
    keepAwakeCalls.add(on);
    return false;
  }
}
