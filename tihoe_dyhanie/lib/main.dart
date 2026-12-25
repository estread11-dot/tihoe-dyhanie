import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/data/app_state.dart';
import 'src/data/key_value_store.dart';
import 'src/services/app_services.dart';
import 'src/services/device_services.dart';
import 'src/services/sound_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // В браузере дерево доступности по умолчанию включается только по
  // запросу; включаем сразу, чтобы экранные дикторы работали без
  // дополнительных действий.
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();

  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString('assets/fonts/roboto_license.txt');
    yield LicenseEntryWithLineBreaks(const ['Шрифт Roboto'], text);
  });

  KeyValueStore store;
  var persistent = true;
  try {
    store = await SharedPrefsStore.open();
  } catch (e) {
    debugPrint('Локальное хранилище недоступно: $e');
    store = MemoryStore();
    persistent = false;
  }

  final device = DeviceServices.platform();
  await device.init();

  runApp(
    TihoeApp(
      services: AppServices(
        state: AppState(store, persistentStorage: persistent),
        sound: AudioPlayersSoundService(),
        device: device,
      ),
    ),
  );
}
