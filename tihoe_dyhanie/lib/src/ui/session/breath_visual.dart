import 'package:material_ui/material_ui.dart';

import '../../model/app_settings.dart';
import '../../model/rhythm.dart';
import '../../model/session_controller.dart';
import '../theme.dart';
import 'breath_painter.dart';

/// Квадратная область с анимацией дыхания. Подстраивается под доступное
/// место и остаётся чёткой при любом размере (векторная отрисовка).
class BreathVisual extends StatelessWidget {
  const BreathVisual({
    super.key,
    required this.source,
    required this.pattern,
    required this.kind,
    required this.reduceMotion,
  });

  final FrameSource source;
  final BreathingPattern pattern;
  final VisualizationKind kind;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final palette = BreathPalette.of(context);
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(minScaleFactor: 1.0, maxScaleFactor: 1.4);
    final labelStyle = Theme.of(context).textTheme.labelLarge!
        .copyWith(fontSize: scaler.scale(14), color: palette.label);
    final showBox = pattern.isFourPhase;

    final description = StringBuffer(switch (kind) {
      VisualizationKind.lungs =>
        'Анимация: лёгкие расширяются на вдохе и '
            'уменьшаются на выдохе, диафрагма на вдохе опускается.',
      VisualizationKind.circle =>
        'Анимация: круг увеличивается на вдохе и уменьшается на выдохе.',
      VisualizationKind.none =>
        'Неподвижная иллюстрация лёгких: показывает текущую фазу без движения.',
    });
    if (showBox) {
      description.write(
        ' Маркер обходит квадрат: вдох, задержка, выдох, задержка.',
      );
    }
    if (reduceMotion) description.write(' Движение уменьшено.');

    return Semantics(
      image: true,
      label: description.toString().trim(),
      child: ExcludeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.biggest.shortestSide;
            return Center(
              child: SizedBox.square(
                dimension: side.isFinite ? side : 280,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: BreathScenePainter(
                      source: source,
                      kind: kind,
                      reduceMotion: reduceMotion,
                      showBox: showBox,
                      palette: palette,
                      labelStyle: labelStyle,
                      surfaceColor: palette.card,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
