import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../model/app_settings.dart';
import '../../model/rhythm.dart';
import '../../services/app_services.dart';
import '../../util/ru_format.dart';
import '../session/breath_painter.dart';
import '../session/breath_visual.dart';
import '../session/session_screen.dart';
import '../theme.dart';
import '../widgets/soft.dart';
import 'rhythm_widgets.dart';

/// Главный экран: режим, ритм, длительность, звук/вибрация и «Начать».
class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key, required this.onOpenGuide});

  final VoidCallback onOpenGuide;

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  final _minutesCtrl = TextEditingController();
  final _durationKey = GlobalKey();

  void _showDuration() {
    final ctx = _durationKey.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      alignment: 0.05,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  bool _customMinutes = false;
  String? _minutesError;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      final minutes = AppServices.of(context).state.rhythm.minutes;
      _customMinutes = !RhythmLimits.presetMinutes.contains(minutes);
      _minutesCtrl.text = '$minutes';
    }
  }

  @override
  void dispose() {
    _minutesCtrl.dispose();
    super.dispose();
  }

  void _start(RhythmSettings rhythm) {
    final errors = rhythm.validate();
    if (_minutesError != null) errors.add(_minutesError!);
    if (errors.isNotEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(errors.join('\n'))));
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => SessionScreen(rhythm: rhythm)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final state = services.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final rhythm = state.rhythm;
        final settings = state.settings;
        void setRhythm(RhythmSettings r) => state.updateRhythm(r);

        final hero = _HeroCard(onOpenGuide: widget.onOpenGuide);
        final modeCard = _modeCard(context, rhythm, setRhythm);
        final rhythmCard = _rhythmCard(context, rhythm, setRhythm);
        final durationCard = _durationCard(context, rhythm, setRhythm);
        final cuesCard = _cuesCard(context, settings);

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.wb_sunny_rounded,
                    color: Sunny.sunStrong,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 10),
                const Flexible(
                  child: Text('Тихое дыхание', overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          body: SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth >= 900;
                if (wide) {
                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 6,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(24, 8, 12, 28),
                              children: [
                                hero,
                                const SizedBox(height: 18),
                                modeCard,
                                const SizedBox(height: 18),
                                durationCard,
                                const SizedBox(height: 18),
                                rhythmCard,
                              ],
                            ),
                          ),
                          Expanded(
                            flex: 5,
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(12, 8, 24, 28),
                              children: [
                                _startPanel(context, rhythm, settings),
                                const SizedBox(height: 18),
                                cuesCard,
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                            children: [
                              hero,
                              const SizedBox(height: 16),
                              modeCard,
                              const SizedBox(height: 16),
                              durationCard,
                              const SizedBox(height: 16),
                              rhythmCard,
                              const SizedBox(height: 16),
                              cuesCard,
                            ],
                          ),
                        ),
                      ),
                    ),
                    _BottomStartBar(
                      summary: _summary(rhythm),
                      onStart: () => _start(rhythm),
                      onEditDuration: _showDuration,
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  String _summary(RhythmSettings r) {
    if (!r.isValid) return 'Проверьте значения';
    final p = r.toPattern();
    return '${minutesText(r.minutes)} · цикл ${durationShort(p.cycle)}';
  }

  Widget _modeCard(
    BuildContext context,
    RhythmSettings r,
    ValueChanged<RhythmSettings> set,
  ) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardTitle('Режим дыхания'),
          const SizedBox(height: 12),
          for (final m in BreathingMode.values) ...[
            _ModeTile(
              mode: m,
              selected: r.mode == m,
              onTap: () => set(r.copyWith(mode: m)),
            ),
            if (m != BreathingMode.values.last) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _rhythmCard(
    BuildContext context,
    RhythmSettings r,
    ValueChanged<RhythmSettings> set,
  ) {
    final theme = Theme.of(context);
    final pattern = r.isValid ? r.toPattern() : null;

    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle(
            'Ритм',
            trailing: TextButton.icon(
              onPressed: r.resetCurrentMode() == r
                  ? null
                  : () => set(r.resetCurrentMode()),
              icon: const Icon(Icons.restart_alt_rounded, size: 20),
              label: const Text('Сбросить к примеру'),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            r.mode.description,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          ...switch (r.mode) {
            BreathingMode.noHolds => [
              SecondsStepper(
                label: 'Вдох',
                kind: PhaseKind.inhale,
                value: r.simpleInhale,
                min: RhythmLimits.breathMin,
                max: RhythmLimits.breathMax,
                onChanged: (v) => set(r.copyWith(simpleInhale: v)),
              ),
              SecondsStepper(
                label: 'Выдох',
                kind: PhaseKind.exhale,
                value: r.simpleExhale,
                min: RhythmLimits.breathMin,
                max: RhythmLimits.breathMax,
                onChanged: (v) => set(r.copyWith(simpleExhale: v)),
              ),
            ],
            BreathingMode.box => [
              SecondsStepper(
                label: 'Сторона квадрата',
                value: r.boxSide,
                min: RhythmLimits.boxMin,
                max: RhythmLimits.boxMax,
                onChanged: (v) => set(r.copyWith(boxSide: v)),
              ),
            ],
            BreathingMode.custom => [
              SecondsStepper(
                label: 'Вдох',
                kind: PhaseKind.inhale,
                value: r.customInhale,
                min: RhythmLimits.breathMin,
                max: RhythmLimits.breathMax,
                onChanged: (v) => set(r.copyWith(customInhale: v)),
              ),
              _HoldRow(
                label: 'Задержка после вдоха',
                kind: PhaseKind.holdAfterInhale,
                on: r.customHoldInOn,
                value: r.customHoldIn,
                onToggle: (v) => set(r.copyWith(customHoldInOn: v)),
                onChanged: (v) => set(r.copyWith(customHoldIn: v)),
              ),
              SecondsStepper(
                label: 'Выдох',
                kind: PhaseKind.exhale,
                value: r.customExhale,
                min: RhythmLimits.breathMin,
                max: RhythmLimits.breathMax,
                onChanged: (v) => set(r.copyWith(customExhale: v)),
              ),
              _HoldRow(
                label: 'Задержка после выдоха',
                kind: PhaseKind.holdAfterExhale,
                on: r.customHoldOutOn,
                value: r.customHoldOut,
                onToggle: (v) => set(r.copyWith(customHoldOutOn: v)),
                onChanged: (v) => set(r.copyWith(customHoldOut: v)),
              ),
            ],
          },
          if (pattern != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(
                  alpha: 0.55,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '${pattern.describe()}. Один цикл — ${durationShort(pattern.cycle)}.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            'Значения — лишь пример для начала, а не рекомендация. Выберите '
            'длительность, при которой дышать комфортно и без усилия.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _durationCard(
    BuildContext context,
    RhythmSettings r,
    ValueChanged<RhythmSettings> set,
  ) {
    final theme = Theme.of(context);
    return SoftCard(
      key: _durationKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardTitle('Длительность занятия'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final m in RhythmLimits.presetMinutes)
                ChoiceChip(
                  label: Text('$m мин'),
                  tooltip: minutesText(m),
                  selected: !_customMinutes && r.minutes == m,
                  onSelected: (_) {
                    setState(() {
                      _customMinutes = false;
                      _minutesError = null;
                      _minutesCtrl.text = '$m';
                    });
                    set(r.copyWith(minutes: m));
                  },
                ),
              ChoiceChip(
                label: const Text('Своё'),
                tooltip: 'Своё значение в минутах',
                selected: _customMinutes,
                onSelected: (_) => setState(() => _customMinutes = true),
              ),
            ],
          ),
          if (_customMinutes) ...[
            const SizedBox(height: 14),
            TextField(
              controller: _minutesCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(2),
              ],
              decoration: InputDecoration(
                labelText:
                    'Минут (от ${RhythmLimits.minutesMin} до ${RhythmLimits.minutesMax})',
                errorText: _minutesError,
                suffixText: 'мин',
              ),
              onChanged: (text) {
                final parsed = parseMinutesInput(text);
                setState(() => _minutesError = parsed.error);
                if (parsed.value != null) {
                  set(r.copyWith(minutes: parsed.value));
                }
              },
            ),
          ],
          const SizedBox(height: 12),
          Text(
            'Если время закончится посреди цикла, занятие завершится после '
            'выдоха — это может добавить несколько секунд.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cuesCard(BuildContext context, AppSettings s) {
    final services = AppServices.of(context);
    final device = services.device;
    void update(AppSettings v) => services.state.updateSettings(v);
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CardTitle('Сигналы'),
          const SizedBox(height: 4),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const IconBubble(
              icon: Icons.music_note_rounded,
              background: Sunny.skySoft,
              foreground: Sunny.skyStrong,
            ),
            value: s.soundOn,
            onChanged: (v) => update(s.copyWith(soundOn: v)),
            title: const Text('Звук при смене фазы'),
            subtitle: const Text(
              'Мягкий короткий сигнал. Громкость — в настройках.',
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const IconBubble(
              icon: Icons.vibration_rounded,
              background: Sunny.peachSoft,
              foreground: Sunny.peachStrong,
            ),
            value: s.vibrationOn && device.vibrationAvailable,
            onChanged: device.vibrationAvailable
                ? (v) => update(s.copyWith(vibrationOn: v))
                : null,
            title: const Text('Вибрация'),
            subtitle: device.vibrationNote == null
                ? const Text('Короткий отклик при смене фазы.')
                : Text(device.vibrationNote!),
          ),
        ],
      ),
    );
  }

  Widget _startPanel(BuildContext context, RhythmSettings r, AppSettings s) {
    final theme = Theme.of(context);
    final pattern = r.isValid ? r.toPattern() : null;
    final reduceMotion =
        s.reduceMotion || MediaQuery.disableAnimationsOf(context);
    return SoftCard(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pattern != null)
            SizedBox(
              height: 280,
              child: BreathVisual(
                source: StaticFrameSource(pattern),
                pattern: pattern,
                kind: s.visualization,
                reduceMotion: reduceMotion,
              ),
            ),
          const SizedBox(height: 14),
          Text(
            r.mode.title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            _summary(r),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            onPressed: () => _start(r),
            icon: const Icon(Icons.play_arrow_rounded, size: 28),
            label: const Text('Начать'),
          ),
        ],
      ),
    );
  }
}

/// Солнечная «шапка» с маленькой иллюстрацией и подсказкой.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.onOpenGuide});

  final VoidCallback onOpenGuide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    final pattern = RhythmSettings.defaults.toPattern();
    return SoftCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 8),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [palette.heroStart, palette.heroEnd],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 92,
                  child: BreathVisual(
                    source: StaticFrameSource(pattern, at: 0.8),
                    pattern: pattern,
                    kind: VisualizationKind.lungs,
                    reduceMotion: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Дышите мягко и без усилия: на вдохе живот слегка '
                  'поднимается, на выдохе опускается. Плечи расслаблены, '
                  'максимально глубокий вдох не нужен.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: palette.labelActive,
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onOpenGuide,
              icon: const Icon(Icons.menu_book_rounded, size: 20),
              label: const Text('Подробнее в инструкции'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Крупная карточка выбора режима.
class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.mode,
    required this.selected,
    required this.onTap,
  });

  final BreathingMode mode;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    final scheme = theme.colorScheme;
    final (icon, accent) = switch (mode) {
      BreathingMode.noHolds => (Icons.waves_rounded, palette.inhale),
      BreathingMode.box => (Icons.crop_square_rounded, palette.holdIn),
      BreathingMode.custom => (Icons.tune_rounded, palette.exhale),
    };
    // Один узел доступности: подпись, состояние «выбрано» и действие
    // нажатия от InkWell (содержимое исключено, действие — нет).
    return MergeSemantics(
      child: Semantics(
        selected: selected,
        button: true,
        label: '${mode.title}. ${mode.description}',
        child: Material(
          color: selected
              ? scheme.primaryContainer.withValues(alpha: 0.5)
              : palette.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: 2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
                child: Row(
                  children: [
                    IconBubble(
                      icon: icon,
                      background: accent.soft,
                      foreground: accent.strong,
                      size: 46,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(mode.title, style: theme.textTheme.titleMedium),
                          const SizedBox(height: 2),
                          Text(
                            mode.tagline,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: selected ? scheme.primary : scheme.outline,
                      size: 28,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HoldRow extends StatelessWidget {
  const _HoldRow({
    required this.label,
    required this.kind,
    required this.on,
    required this.value,
    required this.onToggle,
    required this.onChanged,
  });

  final String label;
  final PhaseKind kind;
  final bool on;
  final int value;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = BreathPalette.of(context).accentFor(kind);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Material(
        borderRadius: BorderRadius.circular(18),
        color: accent.soft.withValues(alpha: 0.6),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Column(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: PhaseBadge(kind: kind, size: 30),
                value: on,
                onChanged: onToggle,
                title: Text(label),
                subtitle: Text(on ? 'Включена' : 'Выключена'),
              ),
              if (on)
                SecondsStepper(
                  label: 'Длительность',
                  kind: kind,
                  value: value,
                  min: RhythmLimits.holdMin,
                  max: RhythmLimits.holdMax,
                  onChanged: onChanged,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomStartBar extends StatelessWidget {
  const _BottomStartBar({
    required this.summary,
    required this.onStart,
    required this.onEditDuration,
  });

  final String summary;
  final VoidCallback onStart;

  /// Прокрутить к выбору длительности.
  final VoidCallback onEditDuration;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: LayoutBuilder(
            builder: (context, c) {
              final scale = MediaQuery.textScalerOf(context).scale(1);
              // Сводка нажимается и ведёт к выбору длительности.
              final text = Semantics(
                button: true,
                label: '$summary. Изменить длительность',
                excludeSemantics: true,
                onTap: onEditDuration,
                child: Material(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: 0.6,
                  ),
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onEditDuration,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 20,
                            color: theme.colorScheme.primary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.edit_rounded,
                            size: 16,
                            color: theme.colorScheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
              final button = FilledButton.icon(
                onPressed: onStart,
                icon: const Icon(Icons.play_arrow_rounded, size: 28),
                label: const Text('Начать'),
              );
              // Крупный шрифт на узком экране — сводка над кнопкой.
              if (c.maxWidth < 300 * scale) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [text, const SizedBox(height: 8), button],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: text),
                  const SizedBox(width: 12),
                  button,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
