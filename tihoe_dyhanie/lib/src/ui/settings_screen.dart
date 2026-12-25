import 'package:material_ui/material_ui.dart';

import '../model/app_settings.dart';
import '../model/session_controller.dart';
import '../services/app_services.dart';
import '../services/device_services.dart';
import '../util/ru_format.dart';
import 'theme.dart';
import 'widgets/soft.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final state = services.state;
    final device = services.device;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            final s = state.settings;
            void update(AppSettings v) => state.updateSettings(v);
            final systemReduce = MediaQuery.disableAnimationsOf(context);

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  children: [
                    if (!state.persistentStorage)
                      const _Warning(
                        text:
                            'Локальное хранилище недоступно (например, браузер '
                            'в приватном режиме запрещает его). Настройки и '
                            'история будут потеряны после закрытия.',
                      ),
                    _Group(
                      title: 'Оформление',
                      children: [
                        _Label('Тема'),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final t in ThemePreference.values)
                                ChoiceChip(
                                  label: Text(t.title),
                                  selected: s.theme == t,
                                  onSelected: (_) =>
                                      update(s.copyWith(theme: t)),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    _Group(
                      title: 'Анимация',
                      children: [
                        RadioGroup<VisualizationKind>(
                          groupValue: s.visualization,
                          onChanged: (v) =>
                              update(s.copyWith(visualization: v)),
                          child: Column(
                            children: [
                              for (final k in VisualizationKind.values)
                                RadioListTile<VisualizationKind>(
                                  value: k,
                                  title: Text(k.title),
                                  subtitle: Text(k.description),
                                ),
                            ],
                          ),
                        ),
                        const Divider(),
                        SwitchListTile(
                          value: s.reduceMotion,
                          onChanged: (v) => update(s.copyWith(reduceMotion: v)),
                          title: const Text('Уменьшить движение'),
                          subtitle: Text(
                            systemReduce
                                ? 'В системе уже включено уменьшение анимации — '
                                      'оно учитывается в любом случае.'
                                : 'Без частиц, без изменения размера и без движущегося '
                                      'маркера. Остаются текст, таймер и спокойное '
                                      'выделение текущей фазы.',
                          ),
                        ),
                      ],
                    ),
                    _Group(
                      title: 'Звук',
                      children: [
                        SwitchListTile(
                          value: s.soundOn,
                          onChanged: (v) => update(s.copyWith(soundOn: v)),
                          title: const Text('Мягкий звук при смене фазы'),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              const ExcludeSemantics(
                                child: Icon(Icons.volume_down),
                              ),
                              Expanded(
                                child: Slider(
                                  value: s.volume,
                                  onChanged: s.soundOn
                                      ? (v) => update(s.copyWith(volume: v))
                                      : null,
                                  divisions: 10,
                                  label: '${(s.volume * 100).round()}%',
                                  semanticFormatterCallback: (v) =>
                                      'Громкость ${(v * 100).round()} процентов',
                                ),
                              ),
                              const ExcludeSemantics(
                                child: Icon(Icons.volume_up),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: s.soundOn
                                  ? () => services.sound.play(
                                      SessionCue.inhale,
                                      s.volume,
                                    )
                                  : null,
                              icon: const Icon(Icons.play_circle_outline),
                              label: const Text('Проверить звук'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    _Group(
                      title: 'Вибрация',
                      children: [
                        SwitchListTile(
                          value: s.vibrationOn && device.vibrationAvailable,
                          onChanged: device.vibrationAvailable
                              ? (v) => update(s.copyWith(vibrationOn: v))
                              : null,
                          title: const Text('Короткая вибрация при смене фазы'),
                          subtitle: device.vibrationNote == null
                              ? null
                              : Text(device.vibrationNote!),
                        ),
                      ],
                    ),
                    _Group(
                      title: 'Экран',
                      children: [
                        SwitchListTile(
                          value: s.keepScreenOn,
                          onChanged: (v) => update(s.copyWith(keepScreenOn: v)),
                          title: const Text('Не гасить экран во время занятия'),
                          subtitle: Text(switch (device.keepAwakeSupport) {
                            KeepAwakeSupport.unsupported =>
                              device.keepAwakeNote ?? 'На этом устройстве удерживать экран не получится.',
                            _ => 'Если экран всё же погаснет, занятие встанет на паузу.',
                          }),
                        ),
                      ],
                    ),
                    _Group(
                      title: 'Режим',
                      children: [
                        SwitchListTile(
                          value: s.rememberLastMode,
                          onChanged: (v) =>
                              update(s.copyWith(rememberLastMode: v)),
                          title: const Text('Запоминать последний режим'),
                          subtitle: const Text(
                            'Режим, ритм и длительность сохранятся до следующего запуска.',
                          ),
                        ),
                      ],
                    ),
                    _HistoryGroup(),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: () => showLicensePage(
                          context: context,
                          applicationName: 'Тихое дыхание',
                          applicationVersion: '1.1.0',
                        ),
                        child: const Text('О приложении и лицензии'),
                      ),
                    ),
                    Text(
                      'Все данные хранятся только на этом устройстве. Приложение не '
                      'использует сервер, регистрацию и рекламу.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HistoryGroup extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = AppServices.of(context).state;
    final theme = Theme.of(context);
    final history = state.history;
    return _Group(
      title: 'История занятий',
      children: [
        if (history.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(
              'Здесь появятся завершённые занятия.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else ...[
          for (final e in history.take(10))
            ListTile(
              leading: const IconBubble(
                icon: Icons.air_rounded,
                background: Sunny.skySoft,
                foreground: Sunny.skyStrong,
                size: 38,
              ),
              title: Text(
                '${dateTimeShort(e.startedAt)} · '
                '${durationShort(Duration(seconds: e.activeSeconds))}',
              ),
              subtitle: Text(
                '${e.modeTitle} · ${cyclesText(e.completedCycles)}',
              ),
            ),
          if (history.length > 10)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'и ещё ${history.length - 10}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 16, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.delete_outline),
                label: const Text('Очистить историю'),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Очистить историю?'),
                      content: const Text(
                        'Все записи о занятиях будут удалены с этого устройства. '
                        'Настройки останутся.',
                      ),
                      actions: [
                        TextButton(
                          autofocus: true,
                          onPressed: () => Navigator.of(context).pop(false),
                          child: const Text('Отмена'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(true),
                          child: const Text('Очистить'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true) await state.clearHistory();
                },
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  /// Значок и цвет группы.
  static (IconData, PhaseAccent) _look(String title, BreathPalette p) =>
      switch (title) {
        'Оформление' => (Icons.palette_rounded, p.holdIn),
        'Анимация' => (Icons.air_rounded, p.inhale),
        'Звук' => (Icons.music_note_rounded, p.inhale),
        'Вибрация' => (Icons.vibration_rounded, p.holdOut),
        'Экран' => (Icons.light_mode_rounded, p.holdIn),
        'Режим' => (Icons.bookmark_rounded, p.exhale),
        _ => (Icons.history_rounded, p.exhale),
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    final (icon, accent) = _look(title, palette);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SoftCard(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
              child: Row(
                children: [
                  IconBubble(
                    icon: icon,
                    background: accent.soft,
                    foreground: accent.strong,
                    size: 38,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.titleLarge),
                    ),
                  ),
                ],
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
  );
}

class _Warning extends StatelessWidget {
  const _Warning({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = BreathPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SoftCard(
        color: palette.holdOut.soft,
        borderColor: palette.holdOut.accent,
        child: Text(text, style: TextStyle(color: palette.labelActive)),
      ),
    );
  }
}
