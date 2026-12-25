import 'package:material_ui/material_ui.dart';

import 'guide_screen.dart';
import 'home/practice_screen.dart';
import 'settings_screen.dart';
import 'theme.dart';

/// Основная навигация: нижняя панель на телефоне, боковая — на широком экране.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  static const _destinations = [
    (icon: Icons.air_rounded, selected: Icons.air_rounded, label: 'Практика'),
    (
      icon: Icons.menu_book_outlined,
      selected: Icons.menu_book_rounded,
      label: 'Инструкция',
    ),
    (
      icon: Icons.settings_outlined,
      selected: Icons.settings_rounded,
      label: 'Настройки',
    ),
  ];

  void _select(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      PracticeScreen(onOpenGuide: () => _select(1)),
      const GuideScreen(),
      const SettingsScreen(),
    ];
    final body = IndexedStack(index: _index, children: pages);

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth >= 720) {
          return Scaffold(
            body: Row(
              children: [
                SafeArea(
                  right: false,
                  child: NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: _select,
                    labelType: NavigationRailLabelType.all,
                    groupAlignment: -0.9,
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: ExcludeSemantics(
                        child: Icon(
                          Icons.wb_sunny_rounded,
                          size: 34,
                          color: Sunny.sunStrong,
                        ),
                      ),
                    ),
                    destinations: [
                      for (final d in _destinations)
                        NavigationRailDestination(
                          icon: Icon(d.icon),
                          selectedIcon: Icon(d.selected),
                          label: Text(d.label),
                        ),
                    ],
                  ),
                ),
                VerticalDivider(
                  width: 1,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                Expanded(child: body),
              ],
            ),
          );
        }
        return Scaffold(
          body: body,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _select,
            destinations: [
              for (final d in _destinations)
                NavigationDestination(
                  icon: Icon(d.icon),
                  selectedIcon: Icon(d.selected),
                  label: d.label,
                ),
            ],
          ),
        );
      },
    );
  }
}
