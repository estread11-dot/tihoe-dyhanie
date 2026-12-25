import 'package:material_ui/material_ui.dart';

import '../../model/rhythm.dart';
import '../theme.dart';

/// Светлая карточка со скруглёнными углами и деликатной тенью.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.gradient,
    this.borderColor,
    this.radius = 24,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = BreathPalette.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: borderColor == null
          ? BorderSide.none
          : BorderSide(color: borderColor!, width: 2),
    );
    // Тень снаружи, а фон — у Material: так эффекты нажатия у элементов
    // списка внутри карточки остаются видимыми.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: p.cardShadow,
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: p.cardShadow.withValues(alpha: p.cardShadow.a * 0.6),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Material(
        color: gradient == null ? (color ?? p.card) : Colors.transparent,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: gradient == null
            ? Padding(padding: padding, child: child)
            : Ink(
                decoration: BoxDecoration(gradient: gradient),
                child: Padding(padding: padding, child: child),
              ),
      ),
    );
  }
}

/// Круглый пастельный «пузырь» со значком.
class IconBubble extends StatelessWidget {
  const IconBubble({
    super.key,
    required this.icon,
    required this.background,
    required this.foreground,
    this.size = 44,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: background, shape: BoxShape.circle),
        child: Icon(icon, color: foreground, size: size * 0.55),
      ),
    );
  }
}

/// Значок фазы: цвет + форма (стрелка вверх/вниз или пауза).
class PhaseBadge extends StatelessWidget {
  const PhaseBadge({super.key, required this.kind, this.size = 44});

  final PhaseKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final a = BreathPalette.of(context).accentFor(kind);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: a.soft,
          shape: BoxShape.circle,
          border: Border.all(color: a.strong, width: 2),
        ),
        child: Icon(a.icon, color: a.strong, size: size * 0.58),
      ),
    );
  }
}

/// Заголовок группы на карточке.
class CardTitle extends StatelessWidget {
  const CardTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Semantics(
          header: true,
          child: Text(
            text,
            style: theme.textTheme.titleLarge?.copyWith(fontSize: 19),
          ),
        ),
        ?trailing,
      ],
    );
  }
}
