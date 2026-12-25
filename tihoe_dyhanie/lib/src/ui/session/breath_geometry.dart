import 'dart:math' as math;
import 'dart:ui';

/// Геометрия визуализации в единичных координатах (0..1), чтобы рисунок
/// оставался чётким и пропорциональным при любом размере экрана.
///
/// Параметр `b` — уровень вдоха 0..1 (0 — после выдоха, 1 — после вдоха).
abstract final class LungGeometry {
  static const double diaphragmLeft = 0.12;
  static const double diaphragmRight = 0.88;
  static const double gap = 0.012;

  /// Радиус скругления нижних углов лёгких.
  static const double cornerRadius = 0.045;

  /// Высота краёв диафрагмы.
  static double _edgeY(double b) => 0.87 + 0.02 * b;

  /// Высота купола диафрагмы в центре: на вдохе опускается и уплощается.
  static double apexY(double b) => 0.73 + 0.10 * b;

  /// Диафрагма — квадратичная кривая; x линейно зависит от параметра,
  /// поэтому высоту можно вычислить прямо по x.
  static double diaphragmY(double x, double b) {
    final yE = _edgeY(b);
    final cy = 2 * apexY(b) - yE;
    final t = ((x - diaphragmLeft) / (diaphragmRight - diaphragmLeft)).clamp(
      0.0,
      1.0,
    );
    return yE + 2 * t * (1 - t) * (cy - yE);
  }

  /// Контур левого (для зрителя) лёгкого; правое — зеркальное.
  static Path lung(Rect r, double b, {required bool left}) {
    Offset p(double x, double y) {
      final ux = left ? x : 1 - x;
      return Offset(r.left + ux * r.width, r.top + y * r.height);
    }

    final w = 0.018 * b; // лёгкое немного расширяется наружу
    final apex = (x: 0.38, y: 0.16);
    final outerMid = (x: 0.155 - w, y: 0.50 + 0.02 * b);
    final ox = 0.17 - w;
    final oy = diaphragmY(ox, b) - gap;
    const ix = 0.46;
    final iy = diaphragmY(ix, b) - gap;

    final path = Path()..moveTo(p(apex.x, apex.y).dx, p(apex.x, apex.y).dy);
    void cubic(
      double x1,
      double y1,
      double x2,
      double y2,
      double x3,
      double y3,
    ) {
      final a = p(x1, y1), c = p(x2, y2), e = p(x3, y3);
      path.cubicTo(a.dx, a.dy, c.dx, c.dy, e.dx, e.dy);
    }

    void quad(double x1, double y1, double x2, double y2) {
      final a = p(x1, y1), e = p(x2, y2);
      path.quadraticBezierTo(a.dx, a.dy, e.dx, e.dy);
    }

    // Купол верхушки и выпуклый внешний край.
    cubic(0.28, 0.16, 0.185 - w, 0.29, outerMid.x, outerMid.y);
    cubic(
      0.135 - w,
      0.62 + 0.02 * b,
      0.145 - w,
      oy - 0.10,
      ox + 0.002,
      oy - cornerRadius,
    );
    // Скруглённый нижний внешний угол.
    final bx0 = ox + cornerRadius;
    quad(ox, oy, bx0, diaphragmY(bx0, b) - gap);
    // Нижний край лежит на диафрагме.
    final bx1 = ix - cornerRadius;
    const steps = 16;
    for (var i = 1; i <= steps; i++) {
      final x = bx0 + (bx1 - bx0) * i / steps;
      final q = p(x, diaphragmY(x, b) - gap);
      path.lineTo(q.dx, q.dy);
    }
    // Скруглённый нижний внутренний угол.
    quad(ix, iy, ix + 0.002, iy - cornerRadius);
    // Внутренний край с мягкой выемкой.
    cubic(0.468, iy - 0.09, 0.425, 0.60, 0.42, 0.53);
    cubic(0.415, 0.46, 0.452, 0.42, 0.45, 0.33);
    cubic(0.448, 0.24, 0.43, 0.165, apex.x, apex.y);
    path.close();
    return path;
  }

  /// Растяжение внутренних элементов (бронхи, частицы) вместе с лёгкими.
  static Offset stretch(double x, double y, double b) {
    final k = 1 + 0.16 * b;
    final kx = 1 + 0.05 * b;
    final sy = y <= 0.30 ? y : 0.30 + (y - 0.30) * k;
    return Offset(0.5 + (x - 0.5) * kx, sy);
  }

  /// Ветви бронхов (левая сторона), каждая — ломаная в единичных координатах.
  static const List<List<(double, double)>> bronchiLeft = [
    [(0.5, 0.30), (0.475, 0.335), (0.425, 0.375)],
    [(0.425, 0.375), (0.36, 0.41), (0.29, 0.44)],
    [(0.425, 0.375), (0.395, 0.47), (0.35, 0.58)],
    [(0.39, 0.47), (0.34, 0.495), (0.30, 0.52)],
    [(0.35, 0.58), (0.32, 0.62), (0.28, 0.65)],
    [(0.35, 0.58), (0.365, 0.635), (0.38, 0.68)],
  ];

  /// Пути частиц воздуха (левая сторона): от трахеи вглубь лёгкого.
  static const List<List<(double, double)>> airPathsLeft = [
    [(0.5, 0.04), (0.5, 0.30), (0.425, 0.375), (0.36, 0.41), (0.29, 0.44)],
    [(0.5, 0.04), (0.5, 0.30), (0.425, 0.375), (0.395, 0.47), (0.35, 0.58)],
  ];
}

/// Сглаженная ступенька 0..1.
double smoothstep(double edge0, double edge1, double x) {
  final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// Точка на ломаной по доле длины [s] (0..1).
Offset pointOnPolyline(List<Offset> pts, double s) {
  if (pts.length == 1) return pts.first;
  var total = 0.0;
  for (var i = 1; i < pts.length; i++) {
    total += (pts[i] - pts[i - 1]).distance;
  }
  var target = s.clamp(0.0, 1.0) * total;
  for (var i = 1; i < pts.length; i++) {
    final seg = (pts[i] - pts[i - 1]).distance;
    if (target <= seg || i == pts.length - 1) {
      final t = seg == 0 ? 0.0 : (target / seg).clamp(0.0, 1.0);
      return Offset.lerp(pts[i - 1], pts[i], t)!;
    }
    target -= seg;
  }
  return pts.last;
}

/// Контур квадрата со скруглёнными углами, разбитый на четыре стороны.
///
/// Сторона 0 — вдох (левая, снизу вверх), 1 — задержка после вдоха
/// (верхняя, слева направо), 2 — выдох (правая, сверху вниз),
/// 3 — задержка после выдоха (нижняя, справа налево).
/// Каждая сторона начинается и заканчивается в середине дуги угла,
/// поэтому все стороны одинаковой длины, а конец одной стороны
/// совпадает с началом следующей — маркер не прыгает.
class BoxPath {
  BoxPath(this.rect, double radius)
    : radius = math.min(radius, math.min(rect.width, rect.height) / 2);

  final Rect rect;
  final double radius;

  // Центры углов и углы начала дуг (в радианах; y направлен вниз).
  late final _corners = <(Offset, double)>[
    (Offset(rect.left + radius, rect.bottom - radius), math.pi * 0.75), // НЛ
    (Offset(rect.left + radius, rect.top + radius), math.pi * 1.25), // ВЛ
    (Offset(rect.right - radius, rect.top + radius), math.pi * 1.75), // ВП
    (Offset(rect.right - radius, rect.bottom - radius), math.pi * 0.25), // НП
  ];

  double get _arcHalf => radius * math.pi / 4;

  double _straight(int side) =>
      (side.isEven ? rect.height : rect.width) - 2 * radius;

  double sideLength(int side) => 2 * _arcHalf + _straight(side);

  /// Точка на стороне [side] при доле пути [t] (0..1).
  Offset pointAt(int side, double t) {
    final s = t.clamp(0.0, 1.0) * sideLength(side);
    final (startCenter, startAngle) = _corners[side];
    final (endCenter, endArcMid) = _corners[(side + 1) % 4];
    final straight = _straight(side);
    if (s <= _arcHalf) {
      final a = startAngle + s / radius;
      return startCenter + Offset(math.cos(a), math.sin(a)) * radius;
    }
    if (s <= _arcHalf + straight) {
      final a0 = startAngle + math.pi / 4;
      final from = startCenter + Offset(math.cos(a0), math.sin(a0)) * radius;
      final a1 = endArcMid - math.pi / 4;
      final to = endCenter + Offset(math.cos(a1), math.sin(a1)) * radius;
      final u = straight <= 0 ? 0.0 : (s - _arcHalf) / straight;
      return Offset.lerp(from, to, u)!;
    }
    final rem = s - _arcHalf - straight;
    final a = endArcMid - math.pi / 4 + rem / radius;
    return endCenter + Offset(math.cos(a), math.sin(a)) * radius;
  }

  /// Участок стороны в виде ломаной (для подсветки).
  Path sidePath(int side, {double from = 0, double to = 1, int samples = 48}) {
    final path = Path();
    for (var i = 0; i <= samples; i++) {
      final t = from + (to - from) * i / samples;
      final q = pointAt(side, t);
      if (i == 0) {
        path.moveTo(q.dx, q.dy);
      } else {
        path.lineTo(q.dx, q.dy);
      }
    }
    return path;
  }

  /// Полный контур.
  Path fullPath() =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
}
