import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tihoe_dyhanie/src/ui/theme.dart';

/// Контраст по WCAG 2.x.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  const p = BreathPalette.light;
  final surfaces = {'молочный фон': Sunny.milk, 'белая карточка': Sunny.white};

  test('основной и второстепенный текст читаемы (≥ 4.5:1)', () {
    for (final e in surfaces.entries) {
      expect(
        contrast(Sunny.ink, e.value),
        greaterThanOrEqualTo(4.5),
        reason: e.key,
      );
      expect(
        contrast(Sunny.inkSoft, e.value),
        greaterThanOrEqualTo(4.5),
        reason: e.key,
      );
      expect(
        contrast(Sunny.blue, e.value),
        greaterThanOrEqualTo(4.5),
        reason: 'синие текстовые кнопки на: ${e.key}',
      );
      expect(
        contrast(p.diaphragmLabel, e.value),
        greaterThanOrEqualTo(4.5),
        reason: 'подпись «диафрагма» на: ${e.key}',
      );
    }
    expect(
      contrast(Colors.white, Sunny.blue),
      greaterThanOrEqualTo(4.5),
      reason: 'белый текст на синей кнопке',
    );
  });

  test('текст на пастельных фонах фаз и плашках читаем (≥ 4.5:1)', () {
    for (final a in [p.inhale, p.holdIn, p.exhale, p.holdOut]) {
      expect(contrast(Sunny.ink, a.soft), greaterThanOrEqualTo(4.5));
      expect(contrast(Sunny.ink, a.accent), greaterThanOrEqualTo(4.5));
      expect(contrast(Sunny.inkSoft, a.soft), greaterThanOrEqualTo(4.5));
    }
    expect(contrast(Sunny.ink, p.heroStart), greaterThanOrEqualTo(4.5));
    expect(contrast(Sunny.ink, p.heroEnd), greaterThanOrEqualTo(4.5));
    expect(contrast(Sunny.ink, Sunny.blueSoft), greaterThanOrEqualTo(4.5));
  });

  test('линии, маркер и значки фаз различимы (≥ 3:1)', () {
    for (final a in [p.inhale, p.holdIn, p.exhale, p.holdOut]) {
      for (final bg in [...surfaces.values, a.soft]) {
        expect(contrast(a.strong, bg), greaterThanOrEqualTo(3.0));
      }
    }
    for (final bg in surfaces.values) {
      expect(contrast(p.lungOutline, bg), greaterThanOrEqualTo(3.0));
    }
    expect(
      contrast(Colors.white, p.inhale.strong),
      greaterThanOrEqualTo(3.0),
      reason: 'белый значок на текущем шаге',
    );
  });

  test('тёмная тема: текст читаем', () {
    final dark = buildTheme(Brightness.dark).colorScheme;
    expect(contrast(dark.onSurface, dark.surface), greaterThanOrEqualTo(4.5));
    expect(
      contrast(dark.onSurfaceVariant, dark.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(dark.onSurface, BreathPalette.dark.card),
      greaterThanOrEqualTo(4.5),
    );
    expect(contrast(dark.onPrimary, dark.primary), greaterThanOrEqualTo(4.5));
  });
}
