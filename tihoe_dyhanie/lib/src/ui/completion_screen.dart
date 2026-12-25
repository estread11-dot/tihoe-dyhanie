import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../model/rhythm.dart';
import '../model/session_controller.dart';
import '../util/ru_format.dart';
import 'session/session_screen.dart';
import 'theme.dart';
import 'widgets/soft.dart';

/// Итог занятия — спокойно, без оценок «правильности».
class CompletionScreen extends StatelessWidget {
  const CompletionScreen({
    super.key,
    required this.result,
    required this.rhythm,
  });

  final SessionResult result;
  final RhythmSettings rhythm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = BreathPalette.of(context);
    final extended =
        result.reachedPlannedEnd && result.plan.extension > Duration.zero;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: _SunIllustration(size: 96)),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Text(
                      result.reachedPlannedEnd
                          ? 'Занятие завершено'
                          : 'Вы завершили занятие',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Спасибо, что уделили время себе.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SoftCard(
                    child: Column(
                      children: [
                        _StatRow(
                          icon: Icons.schedule_rounded,
                          accent: palette.inhale,
                          label: 'Время практики',
                          value: durationShort(result.activeDuration),
                          spoken: durationSpoken(result.activeDuration),
                        ),
                        const Divider(height: 26),
                        _StatRow(
                          icon: Icons.autorenew_rounded,
                          accent: palette.holdIn,
                          label: 'Завершённых циклов',
                          value: '${result.completedCycles}',
                          spoken: cyclesText(result.completedCycles),
                        ),
                        const Divider(height: 26),
                        _StatRow(
                          icon: Icons.air_rounded,
                          accent: palette.exhale,
                          label: rhythm.mode.title,
                          value: '',
                          spoken: result.plan.pattern.describe(),
                          detail: result.plan.pattern.describe(),
                        ),
                      ],
                    ),
                  ),
                  if (extended) ...[
                    const SizedBox(height: 12),
                    Text(
                      'Последний цикл был мягко доведён до конца выдоха.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Text(
                    'Вернитесь к обычному дыханию в своём темпе. Можно '
                    'посидеть спокойно ещё немного, прежде чем вставать.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 22),
                  FilledButton.icon(
                    autofocus: true,
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => SessionScreen(rhythm: rhythm),
                      ),
                    ),
                    icon: const Icon(Icons.replay_rounded),
                    label: const Text('Повторить'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.home_rounded),
                    label: const Text('На главный экран'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Простое солнышко: круг с мягкими лучами.
class _SunIllustration extends StatelessWidget {
  const _SunIllustration({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(painter: _SunPainter()),
      ),
    );
  }
}

class _SunPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Sunny.sun.withValues(alpha: 0.45),
            Sunny.sun.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    final ray = Paint()
      ..color = Sunny.peach
      ..strokeWidth = r * 0.11
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 10; i++) {
      final a = i * math.pi / 5;
      final d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * r * 0.62, c + d * r * 0.84, ray);
    }
    canvas.drawCircle(c, r * 0.46, Paint()..color = Sunny.sun);
    canvas.drawCircle(
      c,
      r * 0.46,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 0.05
        ..color = Sunny.sunStrong.withValues(alpha: 0.6),
    );
    // Лёгкая улыбка.
    final smile = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.05
      ..strokeCap = StrokeCap.round
      ..color = Sunny.ink.withValues(alpha: 0.75);
    canvas.drawArc(
      Rect.fromCenter(
        center: c + Offset(0, r * 0.04),
        width: r * 0.42,
        height: r * 0.3,
      ),
      0.25,
      math.pi - 0.5,
      false,
      smile,
    );
    final eye = Paint()..color = Sunny.ink.withValues(alpha: 0.75);
    canvas.drawCircle(c + Offset(-r * 0.15, -r * 0.1), r * 0.045, eye);
    canvas.drawCircle(c + Offset(r * 0.15, -r * 0.1), r * 0.045, eye);
  }

  @override
  bool shouldRepaint(_SunPainter oldDelegate) => false;
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.icon,
    required this.accent,
    required this.label,
    required this.value,
    required this.spoken,
    this.detail,
  });

  final IconData icon;
  final PhaseAccent accent;
  final String label;
  final String value;
  final String spoken;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        label: '$label: $spoken',
        child: ExcludeSemantics(
          child: Row(
            children: [
              IconBubble(
                icon: icon,
                background: accent.soft,
                foreground: accent.strong,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: theme.textTheme.titleMedium),
                    if (detail != null)
                      Text(
                        detail!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (value.isNotEmpty)
                Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
