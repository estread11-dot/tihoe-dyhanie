import 'package:material_ui/material_ui.dart';

import '../../model/rhythm.dart';
import '../theme.dart';
import '../widgets/soft.dart';

/// Поле «− значение +» для длительности в секундах. Значение не может
/// выйти за границы: кнопки на краях диапазона отключаются.
class SecondsStepper extends StatelessWidget {
  const SecondsStepper({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.kind,
    this.enabled = true,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  /// Фаза — для цвета и значка; null — нейтральное оформление.
  final PhaseKind? kind;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    final scheme = theme.colorScheme;
    final accent = kind == null ? null : palette.accentFor(kind!);
    final buttonBg = accent?.soft ?? scheme.primaryContainer;
    final buttonFg = accent?.strong ?? scheme.primary;
    final canDec = enabled && value > min;
    final canInc = enabled && value < max;

    Widget roundButton(IconData icon, String tooltip, VoidCallback? onTap) =>
        IconButton(
          onPressed: onTap,
          tooltip: tooltip,
          icon: Icon(icon),
          style: IconButton.styleFrom(
            backgroundColor: buttonBg,
            foregroundColor: buttonFg,
            disabledBackgroundColor: scheme.surfaceContainerHigh,
            disabledForegroundColor: scheme.outline,
            minimumSize: const Size(50, 50),
            shape: const CircleBorder(),
          ),
        );

    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        roundButton(
          Icons.remove_rounded,
          'Меньше: $label',
          canDec ? () => onChanged(value - 1) : null,
        ),
        Semantics(
          label: '$label: $value с',
          liveRegion: true,
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 70),
              child: Text(
                '$value с',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: enabled ? scheme.onSurface : theme.disabledColor,
                ),
              ),
            ),
          ),
        ),
        roundButton(
          Icons.add_rounded,
          'Больше: $label',
          canInc ? () => onChanged(value + 1) : null,
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 6,
        spacing: 12,
        children: [
          ExcludeSemantics(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (kind != null) ...[
                  PhaseBadge(kind: kind!, size: 30),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: enabled ? null : theme.disabledColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          controls,
        ],
      ),
    );
  }
}
