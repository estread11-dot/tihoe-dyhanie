import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'model/app_settings.dart';
import 'services/app_services.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

class TihoeApp extends StatelessWidget {
  const TihoeApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppServicesScope(
      services: services,
      child: ListenableBuilder(
        listenable: services.state,
        builder: (context, _) {
          final theme = services.state.settings.theme;
          return MaterialApp(
            title: 'Тихое дыхание',
            debugShowCheckedModeBanner: false,
            locale: const Locale('ru'),
            supportedLocales: const [Locale('ru')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            // Светлая тема — по умолчанию; тёмная и системная — только по
            // явному выбору в настройках.
            themeMode: switch (theme) {
              ThemePreference.system => ThemeMode.system,
              ThemePreference.light => ThemeMode.light,
              ThemePreference.dark => ThemeMode.dark,
            },
            // Тёмные значки строки состояния на светлом фоне (и наоборот).
            builder: (context, child) {
              final dark = Theme.of(context).brightness == Brightness.dark;
              return AnnotatedRegion<SystemUiOverlayStyle>(
                value:
                    (dark
                            ? SystemUiOverlayStyle.light
                            : SystemUiOverlayStyle.dark)
                        .copyWith(
                          statusBarColor: Colors.transparent,
                          systemNavigationBarColor: Colors.transparent,
                        ),
                child: child!,
              );
            },
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
