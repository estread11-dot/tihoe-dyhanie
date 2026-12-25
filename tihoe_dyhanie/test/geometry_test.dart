import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tihoe_dyhanie/src/ui/session/breath_geometry.dart';

void main() {
  group('Квадрат', () {
    final geo = BoxPath(const Rect.fromLTWH(10, 20, 300, 300), 36);

    test('конец каждой стороны совпадает с началом следующей', () {
      for (var side = 0; side < 4; side++) {
        final end = geo.pointAt(side, 1);
        final start = geo.pointAt((side + 1) % 4, 0);
        expect((end - start).distance, lessThan(1e-6), reason: 'сторона $side');
      }
    });

    test('все стороны одной длины — одинаковая скорость маркера', () {
      final l0 = geo.sideLength(0);
      for (var side = 1; side < 4; side++) {
        expect(geo.sideLength(side), closeTo(l0, 1e-9));
      }
    });

    test('маркер движется плавно и в нужную сторону', () {
      // 0 — вдох (вверх), 1 — задержка (вправо), 2 — выдох (вниз), 3 — влево.
      final dirs = [
        (Offset p, Offset q) => q.dy < p.dy,
        (Offset p, Offset q) => q.dx > p.dx,
        (Offset p, Offset q) => q.dy > p.dy,
        (Offset p, Offset q) => q.dx < p.dx,
      ];
      for (var side = 0; side < 4; side++) {
        final a = geo.pointAt(side, 0.3);
        final b = geo.pointAt(side, 0.7);
        expect(dirs[side](a, b), isTrue, reason: 'сторона $side');
        Offset? prev;
        for (var i = 0; i <= 200; i++) {
          final p = geo.pointAt(side, i / 200);
          if (prev != null) {
            // Шаг не больше доли длины стороны (без рывков на углах).
            expect(
              (p - prev).distance,
              lessThan(geo.sideLength(side) / 200 + 1e-6),
            );
          }
          prev = p;
        }
      }
    });

    test('маркер остаётся на контуре квадрата', () {
      for (var side = 0; side < 4; side++) {
        for (var i = 0; i <= 20; i++) {
          final p = geo.pointAt(side, i / 20);
          expect(geo.rect.inflate(1e-6).contains(p), isTrue);
        }
      }
    });
  });

  group('Лёгкие и диафрагма', () {
    test('на вдохе диафрагма опускается и становится площе', () {
      double dome(double b) =>
          LungGeometry.diaphragmY(LungGeometry.diaphragmLeft, b) -
          LungGeometry.diaphragmY(0.5, b);
      expect(
        LungGeometry.diaphragmY(0.5, 1),
        greaterThan(LungGeometry.diaphragmY(0.5, 0)),
      );
      expect(dome(1), lessThan(dome(0)));
      expect(dome(1), greaterThan(0), reason: 'остаётся дугой');
    });

    test('лёгкие немного расширяются, но не схлопываются', () {
      const r = Rect.fromLTWH(0, 0, 400, 400);
      for (final left in [true, false]) {
        final small = LungGeometry.lung(r, 0, left: left).getBounds();
        final big = LungGeometry.lung(r, 1, left: left).getBounds();
        expect(big.height, greaterThan(small.height));
        expect(big.width, greaterThanOrEqualTo(small.width));
        // Изменение мягкое (не более ~25 % по высоте)…
        expect(big.height / small.height, lessThan(1.25));
        // …и после выдоха лёгкое остаётся заметным.
        expect(small.height, greaterThan(r.height * 0.5));
        expect(small.width, greaterThan(r.width * 0.25));
      }
    });

    test('лёгкие симметричны', () {
      const r = Rect.fromLTWH(0, 0, 400, 400);
      final l = LungGeometry.lung(r, 0.5, left: true).getBounds();
      final rr = LungGeometry.lung(r, 0.5, left: false).getBounds();
      // Пути хранятся во float32 — допускаем расхождение в тысячные пикселя.
      expect(l.left, closeTo(r.width - rr.right, 1e-3));
      expect(l.height, closeTo(rr.height, 1e-3));
    });

    test('точка на ломаной', () {
      final pts = [Offset.zero, const Offset(10, 0), const Offset(10, 10)];
      expect(pointOnPolyline(pts, 0), Offset.zero);
      expect(pointOnPolyline(pts, 0.5), const Offset(10, 0));
      expect(pointOnPolyline(pts, 0.75), const Offset(10, 5));
      expect(pointOnPolyline(pts, 1), const Offset(10, 10));
    });
  });
}
