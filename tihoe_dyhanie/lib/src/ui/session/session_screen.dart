import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../model/app_settings.dart';
import '../../model/rhythm.dart';
import '../../model/session_controller.dart';
import '../../model/session_engine.dart';
import '../../services/app_services.dart';
import '../../util/ru_format.dart';
import '../completion_screen.dart';
import '../theme.dart';
import '../widgets/soft.dart';
import 'breath_visual.dart';
import 'phase_steps.dart';

/// Экран дыхательной сессии.
///
/// Поведение при сворачивании: если приложение свёрнуто, экран погас или
/// вкладка браузера скрыта, занятие автоматически ставится на паузу
/// (отсчёт и анимация останавливаются). При возвращении показывается
/// объяснение и кнопка «Продолжить».
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.rhythm});

  final RhythmSettings rhythm;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen>
    with SingleTickerProviderStateMixin {
  late final AppServices _services;
  late final BreathingPattern _pattern;
  late final SessionController _c;
  late final Ticker _ticker;
  late final AppLifecycleListener _lifecycle;
  late final DateTime _startedAt;
  bool _leaving = false;
  bool _dialogOpen = false;
  String? _keepAwakeIssue;

  @override
  void initState() {
    super.initState();
    _services = AppServices.read(context);
    _pattern = widget.rhythm.toPattern();
    _startedAt = DateTime.now();
    _c = SessionController(
      plan: SessionPlan(
        pattern: _pattern,
        planned: widget.rhythm.plannedDuration,
      ),
      clock: _services.clockFactory(),
      onCue: _services.playCue,
      onKeepAwakeChanged: _onKeepAwakeChanged,
    );
    _c.display.addListener(_onDisplayChanged);
    _ticker = createTicker((_) => _c.tick());
    _lifecycle = AppLifecycleListener(onHide: _autoPause, onPause: _autoPause);
    // Тикер запускается и останавливается в _onDisplayChanged по статусу.
    _c.start();
  }

  void _autoPause() => _c.pause(PauseReason.background);

  void _onKeepAwakeChanged(bool on) {
    final device = _services.device;
    if (on && !_services.state.settings.keepScreenOn) return;
    device.setKeepScreenOn(on).then((ok) {
      if (!mounted || !on) return;
      final issue = ok
          ? null
          : (device.keepAwakeNote ?? 'Не удалось удержать экран включённым.');
      if (issue != _keepAwakeIssue) setState(() => _keepAwakeIssue = issue);
    });
  }

  void _onDisplayChanged() {
    final status = _c.status;
    if (status == SessionStatus.running) {
      if (!_ticker.isActive) _ticker.start();
    } else if (_ticker.isActive) {
      _ticker.stop(); // на паузе ничего не перерисовываем — экономим заряд
    }
    if (status == SessionStatus.finished && !_leaving) {
      _leaving = true;
      SchedulerBinding.instance.addPostFrameCallback((_) => _openCompletion());
    }
  }

  void _openCompletion() {
    if (!mounted) return;
    final result = _c.result!;
    if (result.activeDuration >= const Duration(seconds: 5)) {
      _services.state.addHistory(
        HistoryEntry(
          startedAt: _startedAt,
          activeSeconds: (result.activeDuration.inMilliseconds / 1000).round(),
          completedCycles: result.completedCycles,
          modeTitle: widget.rhythm.mode.title,
          rhythmText: _pattern.describe(),
          reachedPlannedEnd: result.reachedPlannedEnd,
        ),
      );
    }
    if (_dialogOpen) Navigator.of(context).pop();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => CompletionScreen(result: result, rhythm: widget.rhythm),
      ),
    );
  }

  Future<void> _confirmExit() async {
    if (_c.isFinished || _dialogOpen) return;
    final wasRunning = _c.isRunning;
    _c.pause(PauseReason.user);
    _dialogOpen = true;
    final end = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Завершить занятие?'),
        content: const Text(
          'Можно продолжить с того же места или завершить сейчас.',
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Продолжить занятие'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Завершить'),
          ),
        ],
      ),
    );
    _dialogOpen = false;
    if (!mounted || _c.isFinished) return;
    if (end == true) {
      _c.finishEarly();
    } else if (end == false && wasRunning) {
      _c.resume();
    }
  }

  @override
  void dispose() {
    _c.display.removeListener(_onDisplayChanged);
    _ticker.dispose();
    _lifecycle.dispose();
    _c.dispose();
    _services.device.setKeepScreenOn(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = _services.state;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final settings = state.settings;
        final reduceMotion =
            settings.reduceMotion || MediaQuery.disableAnimationsOf(context);
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmExit();
          },
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.space): _c.togglePause,
              const SingleActivator(LogicalKeyboardKey.escape): _confirmExit,
            },
            child: Focus(
              autofocus: true,
              child: Scaffold(
                appBar: _buildAppBar(context, settings),
                body: SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) => _buildBody(
                      context,
                      constraints,
                      settings,
                      reduceMotion,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, AppSettings settings) {
    final state = _services.state;
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.close_rounded),
        tooltip: 'Завершить занятие',
        onPressed: _confirmExit,
      ),
      title: Text(widget.rhythm.mode.title),
      actions: [
        IconButton(
          icon: Icon(
            settings.soundOn
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
          ),
          tooltip: settings.soundOn
              ? 'Звук включён. Выключить'
              : 'Звук выключен. Включить',
          onPressed: () => state.updateSettings(
            settings.copyWith(soundOn: !settings.soundOn),
          ),
        ),
        PopupMenuButton<Object>(
          icon: const Icon(Icons.tune_rounded),
          tooltip: 'Вид анимации',
          onSelected: (value) {
            if (value is VisualizationKind) {
              state.updateSettings(settings.copyWith(visualization: value));
            } else if (value == #reduceMotion) {
              state.updateSettings(
                settings.copyWith(reduceMotion: !settings.reduceMotion),
              );
            }
          },
          itemBuilder: (context) => [
            for (final kind in VisualizationKind.values)
              CheckedPopupMenuItem<Object>(
                value: kind,
                checked: settings.visualization == kind,
                child: Text(kind.title),
              ),
            const PopupMenuDivider(),
            CheckedPopupMenuItem<Object>(
              value: #reduceMotion,
              checked: settings.reduceMotion,
              child: const Text('Уменьшить движение'),
            ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildBody(
    BuildContext context,
    BoxConstraints constraints,
    AppSettings settings,
    bool reduceMotion,
  ) {
    final kind = settings.visualization;
    final palette = BreathPalette.of(context);
    final wide =
        constraints.maxWidth >= 720 &&
        constraints.maxWidth >= constraints.maxHeight * 0.9;

    // Иллюстрация всегда на экране — во всех четырёх фазах и при любом виде
    // анимации. Плашка паузы лежит поверх неё, поэтому размер иллюстрации
    // не меняется ни при паузе, ни при продолжении.
    Widget visual() => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: palette.cardShadow,
              blurRadius: 28,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: BreathVisual(
                  source: _c,
                  pattern: _pattern,
                  kind: kind,
                  reduceMotion: reduceMotion,
                ),
              ),
            ),
            ValueListenableBuilder<SessionDisplay>(
              valueListenable: _c.display,
              builder: (context, d, _) => d.status == SessionStatus.paused
                  ? Positioned(
                      left: 14,
                      right: 14,
                      top: 14,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 520),
                          child: _PausedBanner(reason: d.pauseReason),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );

    final panel = _SessionPanel(
      controller: _c,
      pattern: _pattern,
      large: wide,
      keepAwakeIssue: _keepAwakeIssue,
      soundIssue: settings.soundOn ? _services.sound.issue : null,
    );

    // Кнопки всегда закреплены внизу и доступны при любом размере шрифта.
    Widget controls() => ValueListenableBuilder<SessionDisplay>(
      valueListenable: _c.display,
      builder: (context, d, _) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: _Controls(
              paused: d.status == SessionStatus.paused,
              onTogglePause: _c.togglePause,
              onFinish: _confirmExit,
            ),
          ),
        ),
      ),
    );

    // Текстовая панель: по центру, при нехватке места прокручивается.
    Widget scrollablePanel({double? maxHeight}) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight ?? double.infinity),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: panel,
          ),
        ),
      ),
    );

    if (wide) {
      return Row(
        children: [
          Expanded(flex: 5, child: visual()),
          Expanded(
            flex: 4,
            child: Column(
              children: [
                Expanded(child: Center(child: scrollablePanel())),
                controls(),
              ],
            ),
          ),
        ],
      );
    }

    // Узкий экран: элементы вертикально. Панель с текстом занимает не больше
    // 60 % места, оставшегося после кнопок (дальше прокручивается),
    // остальное — иллюстрация.
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) => Column(
              children: [
                Expanded(child: visual()),
                scrollablePanel(maxHeight: c.maxHeight * 0.6),
              ],
            ),
          ),
        ),
        controls(),
      ],
    );
  }
}

class _SessionPanel extends StatelessWidget {
  const _SessionPanel({
    required this.controller,
    required this.pattern,
    required this.large,
    required this.keepAwakeIssue,
    required this.soundIssue,
  });

  final SessionController controller;
  final BreathingPattern pattern;

  /// Крупнее на широком экране, где панель стоит рядом с иллюстрацией.
  final bool large;
  final String? keepAwakeIssue;
  final ValueListenable<String?>? soundIssue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    const tabular = [FontFeature.tabularFigures()];
    final hasHolds = pattern.phases.any((p) => p.kind.isHold);

    return ValueListenableBuilder<SessionDisplay>(
      valueListenable: controller.display,
      builder: (context, d, _) {
        final paused = d.status == SessionStatus.paused;
        final phaseStyle =
            (large
                    ? theme.textTheme.displaySmall
                    : theme.textTheme.headlineLarge)
                ?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                );
        final countStyle =
            (large
                    ? theme.textTheme.displayLarge
                    : theme.textTheme.displaySmall)
                ?.copyWith(
                  fontFeatures: tabular,
                  color: scheme.primary,
                  fontWeight: FontWeight.w700,
                );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Название фазы объявляется экранным диктором при смене.
            Semantics(
              liveRegion: true,
              label: paused
                  ? 'Занятие приостановлено. Фаза: ${d.kind.fullName}'
                  : d.kind.fullName,
              child: ExcludeSemantics(
                child: Column(
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PhaseBadge(kind: d.kind, size: large ? 52 : 40),
                          const SizedBox(width: 12),
                          Text(d.kind.title, style: phaseStyle),
                        ],
                      ),
                    ),
                    // Строка уточнения зарезервирована, если в ритме есть
                    // задержки: высота панели не меняется при смене фаз.
                    if (d.kind.subtitle != null || hasHolds)
                      Text(
                        d.kind.subtitle ?? ' ',
                        style:
                            (large
                                    ? theme.textTheme.titleLarge
                                    : theme.textTheme.titleMedium)
                                ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
            Semantics(
              label: 'До смены фазы ${secondsText(d.phaseSecondsLeft)}',
              child: ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${d.phaseSecondsLeft}',
                    textAlign: TextAlign.center,
                    style: countStyle,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            PhaseSteps(
              pattern: pattern,
              currentIndex: d.phaseIndex,
              large: large,
            ),
            const SizedBox(height: 12),
            Semantics(
              label:
                  'Осталось ${durationSpoken(Duration(seconds: d.totalSecondsLeft))}. '
                  'Завершено ${cyclesText(d.completedCycles)}.',
              child: ExcludeSemantics(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _InfoPill(
                      icon: Icons.schedule_rounded,
                      label: 'Осталось ',
                      value: clockText(d.totalSecondsLeft),
                    ),
                    _InfoPill(
                      icon: Icons.autorenew_rounded,
                      label: 'Циклов: ',
                      value: '${d.completedCycles}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (kIsWeb || MediaQuery.sizeOf(context).width >= 720)
              Text(
                'Пробел — пауза или продолжение, Esc — завершить',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            if (keepAwakeIssue != null) _Note(text: keepAwakeIssue!),
            if (soundIssue != null)
              ValueListenableBuilder<String?>(
                valueListenable: soundIssue!,
                builder: (context, issue, _) => issue == null
                    ? const SizedBox.shrink()
                    : _Note(text: issue),
              ),
          ],
        );
      },
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: label,
                    style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  TextSpan(
                    text: value,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              style: theme.textTheme.titleSmall,
            ),
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.paused,
    required this.onTogglePause,
    required this.onFinish,
  });

  final bool paused;
  final VoidCallback onTogglePause;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    final pauseButton = FilledButton.icon(
      onPressed: onTogglePause,
      icon: Icon(paused ? Icons.play_arrow_rounded : Icons.pause_rounded),
      label: Text(paused ? 'Продолжить' : 'Пауза'),
    );
    final finishButton = OutlinedButton.icon(
      onPressed: onFinish,
      icon: const Icon(Icons.stop_rounded),
      label: const Text('Завершить'),
    );
    return LayoutBuilder(
      builder: (context, c) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        if (c.maxWidth < 330 * scale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [pauseButton, const SizedBox(height: 10), finishButton],
          );
        }
        return Row(
          children: [
            Expanded(child: pauseButton),
            const SizedBox(width: 12),
            Expanded(child: finishButton),
          ],
        );
      },
    );
  }
}

class _PausedBanner extends StatelessWidget {
  const _PausedBanner({required this.reason});

  final PauseReason? reason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    final accent = palette.holdIn;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
      decoration: BoxDecoration(
        color: accent.soft,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.accent, width: 2),
        boxShadow: [
          BoxShadow(
            color: palette.cardShadow,
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBubble(
            icon: Icons.pause_rounded,
            background: palette.card,
            foreground: accent.strong,
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Занятие приостановлено',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: palette.labelActive,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reason == PauseReason.background
                      ? 'Приложение было свёрнуто или вкладка скрыта, поэтому '
                            'отсчёт остановлен. Нажмите «Продолжить», когда будете готовы.'
                      : 'Отсчёт и анимация остановлены. Продолжите, когда будете готовы.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.labelActive,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
