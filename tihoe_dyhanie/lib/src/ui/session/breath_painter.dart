import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../model/app_settings.dart';
import '../../model/rhythm.dart';
import '../../model/session_controller.dart';
import '../../model/session_engine.dart';
import '../theme.dart';
import 'breath_geometry.dart';

/// Рисует всю сцену дыхания по одному снимку состояния: лёгкие или круг,
/// диафрагму, частицы и квадрат с маркером. Всё вычисляется из
/// [FrameSource.frame], поэтому при паузе анимация останавливается
/// вместе с таймером, а после продолжения идёт с того же места.
///
/// Режимы движения:
/// * обычный — лёгкие расширяются, заполнение растёт, частицы, маркер идёт
///   по стороне квадрата;
/// * «Уменьшить движение» — размер и положение неизменны, частиц нет,
///   маркер стоит в середине текущей стороны; меняется только мягкость
///   заливки;
/// * «Без анимации» — неподвижная иллюстрация: состояние лёгких меняется
///   только при смене фазы (после вдоха — наполненные, после выдоха — светлые).
class BreathScenePainter extends CustomPainter {
  BreathScenePainter({
    required this.source,
    required this.kind,
    required this.reduceMotion,
    required this.showBox,
    required this.palette,
    required this.labelStyle,
    this.surfaceColor = Sunny.white,
  }) : super(repaint: source);

  final FrameSource source;
  final VisualizationKind kind;
  final bool reduceMotion;
  final bool showBox;
  final BreathPalette palette;
  final TextStyle labelStyle;
  final Color surfaceColor;

  bool get _static => kind == VisualizationKind.none;
  bool get _calm => reduceMotion || _static;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = source.frame;
    final side = math.min(size.width, size.height);
    // В слишком маленькой области рисовать нечего (например, при очень
    // крупном шрифте на маленьком экране) — текст и таймер остаются.
    if (side < 48) return;
    final area = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: side,
      height: side,
    );

    var inner = area;
    final labelSpace = showBox ? _labelExtent(side) : 0.0;
    final hasBox = showBox && side - 2 * labelSpace >= 60;
    if (hasBox) inner = area.deflate(labelSpace).deflate(side * 0.06);

    _paintSunGlow(canvas, inner);
    if (hasBox) _paintBox(canvas, area.deflate(labelSpace), frame, side);

    switch (kind) {
      case VisualizationKind.lungs:
      case VisualizationKind.none:
        _paintLungs(canvas, inner, frame);
      case VisualizationKind.circle:
        _paintCircle(canvas, inner, frame);
    }

    // Пауза: лёгкая светлая вуаль вместо затемнения (плюс плашка с текстом).
    if (source.isPaused) {
      canvas.drawRect(
        area.inflate(2),
        Paint()..color = surfaceColor.withValues(alpha: 0.45),
      );
    }
  }

  /// Уровень наполнения для формы и для заливки.
  ({double shape, double fill}) _levels(SessionFrame f) {
    if (_static) {
      final full =
          f.kind == PhaseKind.inhale || f.kind == PhaseKind.holdAfterInhale;
      return (shape: 0.5, fill: full ? 1.0 : 0.0);
    }
    if (reduceMotion) return (shape: 0.5, fill: f.breath);
    return (shape: f.breath, fill: f.breath);
  }

  void _paintSunGlow(Canvas canvas, Rect r) {
    final c = Offset(r.center.dx, r.top + r.height * 0.42);
    final radius = r.width * 0.62;
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.sunGlow.withValues(alpha: 0.75),
            palette.sunGlow.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: radius)),
    );
  }

  // ---------------------------------------------------------------- лёгкие

  void _paintLungs(Canvas canvas, Rect r, SessionFrame f) {
    final lv = _levels(f);
    final gb = lv.shape;
    final b = lv.fill;
    final s = r.width;
    Offset u(double x, double y) =>
        Offset(r.left + x * s, r.top + y * r.height);
    Offset su(double x, double y) {
      final q = LungGeometry.stretch(x, y, gb);
      return u(q.dx, q.dy);
    }

    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, 0.017 * s)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..color = palette.lungOutline;

    // Трахея — мягкая «капсула».
    final tracheaW = 0.05 * s;
    final trachea = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        u(0.5, 0).dx - tracheaW / 2,
        u(0, 0.045).dy,
        u(0.5, 0).dx + tracheaW / 2,
        su(0.5, 0.31).dy,
      ),
      Radius.circular(tracheaW / 2),
    );
    canvas.drawRRect(trachea, Paint()..color = palette.lungBase);
    canvas.drawRRect(
      trachea,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, 0.012 * s)
        ..color = palette.lungOutline,
    );

    for (final left in [true, false]) {
      final path = LungGeometry.lung(r, gb, left: left);
      final bounds = path.getBounds();

      // Мягкая тень под лёгким, чтобы оно читалось на светлом фоне.
      canvas.drawPath(
        path.shift(Offset(0, 0.012 * s)),
        Paint()
          ..color = palette.lungOutline.withValues(alpha: 0.12)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 0.012 * s),
      );

      canvas.save();
      canvas.clipPath(path);
      canvas.drawRect(bounds, Paint()..color = palette.lungBase);

      // Небесно-голубое заполнение: на вдохе ярче и выше, на выдохе
      // плавно светлеет. Никогда не пустое и не «переполненное».
      final level = _calm ? 0.66 : 0.30 + 0.62 * b;
      final alpha = _calm ? 0.35 + 0.65 * b : 0.45 + 0.55 * b;
      final top = bounds.bottom - level * bounds.height;
      final feather = 0.08 * bounds.height;
      final fillRect = Rect.fromLTRB(
        bounds.left,
        top - feather,
        bounds.right,
        bounds.bottom,
      );
      canvas.drawRect(
        fillRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              palette.lungFill.withValues(alpha: 0),
              palette.lungFill.withValues(alpha: alpha),
              palette.lungFillDeep.withValues(alpha: alpha),
            ],
            stops: [0, (2 * feather / fillRect.height).clamp(0.0, 1.0), 1],
          ).createShader(fillRect),
      );

      // Бронхи — светлые мягкие линии.
      final bronchi = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = palette.airway.withValues(alpha: 0.75);
      for (var i = 0; i < LungGeometry.bronchiLeft.length; i++) {
        final branch = LungGeometry.bronchiLeft[i];
        bronchi.strokeWidth = math.max(1.2, (i == 0 ? 0.018 : 0.011) * s);
        final pts = branch
            .map((p) => su(left ? p.$1 : 1 - p.$1, p.$2))
            .toList();
        canvas.drawPath(
          Path()
            ..moveTo(pts[0].dx, pts[0].dy)
            ..quadraticBezierTo(pts[1].dx, pts[1].dy, pts[2].dx, pts[2].dy),
          bronchi,
        );
      }

      // Блик — делает рисунок объёмным и дружелюбным.
      final shineCenter = Offset(
        bounds.left + bounds.width * (left ? 0.36 : 0.64),
        bounds.top + bounds.height * 0.24,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: shineCenter,
          width: bounds.width * 0.22,
          height: bounds.height * 0.13,
        ),
        Paint()..color = Colors.white.withValues(alpha: 0.55),
      );
      canvas.restore();

      canvas.drawPath(path, outline);
    }

    if (!_calm && f.airflow != 0) {
      _paintParticles(canvas, f, s, su);
    }

    _paintDiaphragm(canvas, r, gb, s);
  }

  void _paintParticles(
    Canvas canvas,
    SessionFrame f,
    double s,
    Offset Function(double, double) su,
  ) {
    final p = f.progress;
    // Плавное появление в начале фазы и исчезание в конце: на стыке фаз
    // частиц не видно, поэтому нет скачков.
    final envelope = smoothstep(0, 0.12, p) * (1 - smoothstep(0.86, 1, p));
    if (envelope <= 0.001) return;

    final paths = <List<Offset>>[];
    for (final left in [true, false]) {
      for (final ap in LungGeometry.airPathsLeft) {
        paths.add(ap.map((q) => su(left ? q.$1 : 1 - q.$1, q.$2)).toList());
      }
    }
    const count = 12;
    final glow = Paint()
      ..maskFilter = MaskFilter.blur(
        BlurStyle.normal,
        math.max(1.0, 0.012 * s),
      );
    final ring = Paint()..style = PaintingStyle.fill;
    final core = Paint()..color = Colors.white;
    for (var i = 0; i < count; i++) {
      final phase = (i * 0.6180339887) % 1.0;
      var pos = (phase + 0.9 * p) % 1.0;
      if (f.airflow < 0) pos = 1 - pos; // на выдохе — наружу
      final edge = smoothstep(0, 0.12, pos) * (1 - smoothstep(0.85, 1, pos));
      final a = envelope * edge;
      if (a <= 0.01) continue;
      final c = pointOnPolyline(paths[i % paths.length], pos);
      final radius = (0.009 + 0.004 * edge) * s;
      glow.color = palette.lungFill.withValues(alpha: 0.6 * a);
      canvas.drawCircle(c, radius * 2.0, glow);
      ring.color = palette.particle.withValues(alpha: 0.85 * a);
      canvas.drawCircle(c, radius, ring);
      core.color = Colors.white.withValues(alpha: 0.95 * a);
      canvas.drawCircle(c, radius * 0.5, core);
    }
  }

  void _paintDiaphragm(Canvas canvas, Rect r, double gb, double s) {
    const steps = 40;
    final path = Path();
    for (var i = 0; i <= steps; i++) {
      final x =
          LungGeometry.diaphragmLeft +
          (LungGeometry.diaphragmRight - LungGeometry.diaphragmLeft) *
              i /
              steps;
      final q = Offset(
        r.left + x * s,
        r.top + LungGeometry.diaphragmY(x, gb) * r.height,
      );
      if (i == 0) {
        path.moveTo(q.dx, q.dy);
      } else {
        path.lineTo(q.dx, q.dy);
      }
    }
    // Тёплая персиковая дуга с чуть более тёмным краем.
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      path,
      base
        ..strokeWidth = math.max(5, 0.04 * s)
        ..color = palette.diaphragmEdge,
    );
    canvas.drawPath(
      path,
      base
        ..strokeWidth = math.max(3, 0.028 * s)
        ..color = palette.diaphragm,
    );

    if (s >= 200) {
      final tp = TextPainter(
        text: TextSpan(
          text: 'диафрагма',
          style: labelStyle.copyWith(
            fontSize: (labelStyle.fontSize ?? 13) * 0.92,
            color: palette.diaphragmLabel,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = r.left + LungGeometry.diaphragmRight * s - tp.width;
      final y =
          r.top +
          LungGeometry.diaphragmY(LungGeometry.diaphragmRight, gb) * r.height +
          0.035 * s;
      if (y + tp.height <= r.bottom + 0.08 * s) {
        tp.paint(canvas, Offset(x, y));
      }
    }
  }

  // ------------------------------------------------------------------ круг

  void _paintCircle(Canvas canvas, Rect r, SessionFrame f) {
    final lv = _levels(f);
    final c = r.center;
    final maxR = r.width * 0.44;
    final minR = r.width * 0.25;
    final radius = minR + (maxR - minR) * lv.shape;
    final b = lv.fill;

    canvas.drawCircle(
      c,
      maxR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, r.width * 0.012)
        ..color = palette.exhale.accent.withValues(alpha: 0.8),
    );

    final alpha = _calm ? 0.35 + 0.65 * b : 0.5 + 0.5 * b;
    final circle = Rect.fromCircle(center: c, radius: radius);
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [
            palette.lungBase,
            palette.lungFill.withValues(alpha: alpha),
            palette.lungFillDeep.withValues(alpha: alpha),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(circle),
    );
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2, r.width * 0.017)
        ..color = palette.lungOutline,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: c + Offset(-radius * 0.35, -radius * 0.42),
        width: radius * 0.45,
        height: radius * 0.24,
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.5),
    );
  }

  // --------------------------------------------------------------- квадрат

  static const _sideNames = ['Вдох', 'Задержка', 'Выдох', 'Задержка'];
  static const _sideKinds = [
    PhaseKind.inhale,
    PhaseKind.holdAfterInhale,
    PhaseKind.exhale,
    PhaseKind.holdAfterExhale,
  ];

  double _labelExtent(double side) {
    final tp = _label('Задержка', true);
    return tp.height + 10 + math.max(6, side * 0.02);
  }

  TextPainter _label(String text, bool active) => TextPainter(
    text: TextSpan(
      text: text,
      style: labelStyle.copyWith(
        color: active ? palette.labelActive : palette.label,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();

  void _paintBox(Canvas canvas, Rect box, SessionFrame f, double side) {
    final geo = BoxPath(box, box.width * 0.14);
    final w = math.max(3.0, box.width * 0.013);
    final activeSide = f.phaseIndex.clamp(0, 3);
    final accent = palette.accentFor(_sideKinds[activeSide]);

    // Неактивный контур: светлый, но различимый.
    canvas.drawPath(
      geo.fullPath(),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = palette.boxTrack,
    );

    // Текущая сторона: широкая пастельная подсветка + насыщенная толстая
    // линия со скруглёнными концами (отличается формой, а не только цветом).
    final sidePath = geo.sidePath(activeSide);
    canvas.drawPath(
      sidePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = w * 4.2
        ..color = accent.accent.withValues(alpha: 0.45),
    );
    canvas.drawPath(
      sidePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = w * 1.9
        ..color = accent.strong,
    );

    // Подписи сторон; текущая — в цветной «таблетке» с рамкой.
    for (var i = 0; i < 4; i++) {
      final active = i == activeSide;
      final tp = _label(_sideNames[i], active);
      final gapPx = math.max(5.0, side * 0.014);
      final padX = 8.0, padY = 3.0;
      final halfH = tp.height / 2 + padY;
      canvas.save();
      switch (i) {
        case 0:
          canvas.translate(box.left - gapPx - halfH - w, box.center.dy);
          canvas.rotate(-math.pi / 2);
        case 1:
          canvas.translate(box.center.dx, box.top - gapPx - halfH - w);
        case 2:
          canvas.translate(box.right + gapPx + halfH + w, box.center.dy);
          canvas.rotate(math.pi / 2);
        case 3:
          canvas.translate(box.center.dx, box.bottom + gapPx + halfH + w);
      }
      if (active) {
        final a = palette.accentFor(_sideKinds[i]);
        final pill = RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset.zero,
            width: tp.width + padX * 2,
            height: tp.height + padY * 2,
          ),
          Radius.circular(tp.height),
        );
        canvas.drawRRect(pill, Paint()..color = a.soft);
        canvas.drawRRect(
          pill,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = a.strong,
        );
      }
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    // Маркер: в обычном режиме проходит сторону ровно за время фазы,
    // в спокойных режимах стоит в середине текущей стороны.
    final t = _calm ? 0.5 : f.progress;
    final pos = geo.pointAt(activeSide, t);
    final mr = w * 3.4;
    canvas.drawCircle(
      pos,
      mr * 1.5,
      Paint()
        ..color = accent.accent.withValues(alpha: 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, mr * 0.6),
    );
    canvas.drawCircle(pos, mr, Paint()..color = Colors.white);
    canvas.drawCircle(
      pos,
      mr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.75
        ..color = accent.strong,
    );
    _paintGlyph(canvas, pos, mr * 0.62, _sideKinds[activeSide], accent.strong);
  }

  /// Форма внутри маркера: ↑ вдох, ↓ выдох, ‖ задержки.
  void _paintGlyph(
    Canvas canvas,
    Offset c,
    double r,
    PhaseKind kind,
    Color color,
  ) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(1.6, r * 0.32)
      ..color = color;
    switch (kind) {
      case PhaseKind.inhale:
      case PhaseKind.exhale:
        final dir = kind == PhaseKind.inhale ? -1.0 : 1.0;
        final tip = c + Offset(0, dir * r * 0.8);
        canvas.drawLine(c - Offset(0, dir * r * 0.75), tip, paint);
        canvas.drawPath(
          Path()
            ..moveTo(tip.dx - r * 0.55, tip.dy - dir * r * 0.5)
            ..lineTo(tip.dx, tip.dy)
            ..lineTo(tip.dx + r * 0.55, tip.dy - dir * r * 0.5),
          paint,
        );
      case PhaseKind.holdAfterInhale:
      case PhaseKind.holdAfterExhale:
        canvas.drawLine(
          c + Offset(-r * 0.32, -r * 0.6),
          c + Offset(-r * 0.32, r * 0.6),
          paint,
        );
        canvas.drawLine(
          c + Offset(r * 0.32, -r * 0.6),
          c + Offset(r * 0.32, r * 0.6),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(BreathScenePainter old) =>
      old.source != source ||
      old.kind != kind ||
      old.reduceMotion != reduceMotion ||
      old.showBox != showBox ||
      old.palette != palette ||
      old.labelStyle != labelStyle ||
      old.surfaceColor != surfaceColor;
}

/// Неподвижный источник кадра — для превью на главном экране.
class StaticFrameSource implements FrameSource {
  StaticFrameSource(BreathingPattern pattern, {double at = 0.55})
    : frame = SessionPlan(pattern: pattern, planned: const Duration(minutes: 1))
          .frameAt(
            Duration(
              microseconds: (pattern.phases.first.duration.inMicroseconds * at)
                  .round(),
            ),
          );

  @override
  final SessionFrame frame;

  @override
  bool get isPaused => false;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void removeListener(VoidCallback listener) {}
}
