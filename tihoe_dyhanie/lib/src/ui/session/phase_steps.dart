import 'package:material_ui/material_ui.dart';

import '../../model/rhythm.dart';
import '../theme.dart';

/// Шаги цикла с выделением текущего. У каждой фазы свой цвет и значок
/// (↑ вдох, ‖ задержка, ↓ выдох); текущий шаг выделен ещё и рамкой,
/// жирным шрифтом и словом «текущий» для экранного диктора.
/// Размеры шагов не меняются при смене фазы — строки не перестраиваются.
class PhaseSteps extends StatelessWidget {
  const PhaseSteps({
    super.key,
    required this.pattern,
    required this.currentIndex,
    this.large = false,
  });

  final BreathingPattern pattern;
  final int currentIndex;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = BreathPalette.of(context);
    final count = pattern.phases.length;
    final baseStyle = large
        ? theme.textTheme.titleMedium
        : theme.textTheme.labelLarge;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < count; i++)
          Builder(
            builder: (context) {
              final phase = pattern.phases[i];
              final accent = palette.accentFor(phase.kind);
              final active = i == currentIndex;
              final secs = phase.duration.inSeconds;
              final label = phase.kind.isHold ? 'Задержка' : phase.kind.title;
              return Semantics(
                selected: active,
                label:
                    'Шаг ${i + 1} из $count: ${phase.kind.fullName}, '
                    '$secs с${active ? ', текущий' : ''}',
                child: ExcludeSemantics(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: EdgeInsets.fromLTRB(
                      large ? 10 : 8,
                      large ? 8 : 6,
                      large ? 16 : 12,
                      large ? 8 : 6,
                    ),
                    decoration: BoxDecoration(
                      color: active ? accent.soft : palette.card,
                      borderRadius: BorderRadius.circular(40),
                      // Одинаковая толщина рамки — размер шага не меняется.
                      border: Border.all(
                        color: active
                            ? accent.strong
                            : theme.colorScheme.outlineVariant,
                        width: 2,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: large ? 26 : 22,
                          height: large ? 26 : 22,
                          decoration: BoxDecoration(
                            color: active ? accent.strong : accent.soft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            accent.icon,
                            size: large ? 17 : 15,
                            color: active ? Colors.white : accent.strong,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Невидимая жирная копия резервирует ширину.
                        Flexible(
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Opacity(
                                opacity: 0,
                                child: Text(
                                  '${i + 1}. $label',
                                  style: baseStyle?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Text(
                                '${i + 1}. $label',
                                style: baseStyle?.copyWith(
                                  fontWeight: active
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: active
                                      ? palette.labelActive
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
