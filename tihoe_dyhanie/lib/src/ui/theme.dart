import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../model/rhythm.dart';

/// Палитра «солнечного утра».
///
/// Контраст (WCAG): основной текст на фоне 11.3:1, второстепенный 5.7:1,
/// белый текст на синей кнопке 5.2:1, основной текст на пастельных акцентах
/// ≥ 6.5:1. Пастельные цвета используются для заливок и фона, а линии и
/// значки фаз — их насыщенными вариантами (≥ 3.5:1 на белом).
abstract final class Sunny {
  static const milk = Color(0xFFFFF9F2);
  static const white = Color(0xFFFFFFFF);
  static const ink = Color(0xFF243858);
  static const inkSoft = Color(0xFF526580);
  static const blue = Color(0xFF2563EB);
  static const blueSoft = Color(0xFFE3ECFF);
  static const sun = Color(0xFFFFD166);
  static const peach = Color(0xFFFFB38A);
  static const sky = Color(0xFF73CFFF);
  static const lavender = Color(0xFFC8B6FF);

  // Насыщенные варианты для линий и значков.
  static const skyStrong = Color(0xFF0B8BD9);
  static const sunStrong = Color(0xFFB07A00);
  static const lavenderStrong = Color(0xFF7B5CE5);
  static const peachStrong = Color(0xFFD9652B);

  // Очень светлые варианты для фонов.
  static const skySoft = Color(0xFFDDF3FF);
  static const sunSoft = Color(0xFFFFF1C7);
  static const lavenderSoft = Color(0xFFEFE9FF);
  static const peachSoft = Color(0xFFFFE8DB);
}

/// Цвет и форма фазы: пастельный фон, акцент, насыщенный цвет для линий
/// и значок (стрелка вверх/вниз или пауза), чтобы фаза различалась не
/// только цветом.
@immutable
class PhaseAccent {
  const PhaseAccent({
    required this.soft,
    required this.accent,
    required this.strong,
    required this.icon,
  });

  final Color soft;
  final Color accent;
  final Color strong;
  final IconData icon;

  static PhaseAccent lerp(PhaseAccent a, PhaseAccent b, double t) =>
      PhaseAccent(
        soft: Color.lerp(a.soft, b.soft, t)!,
        accent: Color.lerp(a.accent, b.accent, t)!,
        strong: Color.lerp(a.strong, b.strong, t)!,
        icon: t < 0.5 ? a.icon : b.icon,
      );
}

/// Цвета оформления и иллюстрации.
@immutable
class BreathPalette extends ThemeExtension<BreathPalette> {
  const BreathPalette({
    required this.card,
    required this.cardShadow,
    required this.heroStart,
    required this.heroEnd,
    required this.lungOutline,
    required this.lungBase,
    required this.lungFill,
    required this.lungFillDeep,
    required this.airway,
    required this.particle,
    required this.diaphragm,
    required this.diaphragmEdge,
    required this.diaphragmLabel,
    required this.sunGlow,
    required this.boxTrack,
    required this.label,
    required this.labelActive,
    required this.inhale,
    required this.holdIn,
    required this.exhale,
    required this.holdOut,
  });

  final Color card;
  final Color cardShadow;
  final Color heroStart;
  final Color heroEnd;
  final Color lungOutline;
  final Color lungBase;
  final Color lungFill;
  final Color lungFillDeep;
  final Color airway;
  final Color particle;
  final Color diaphragm;
  final Color diaphragmEdge;
  final Color diaphragmLabel;
  final Color sunGlow;
  final Color boxTrack;
  final Color label;
  final Color labelActive;
  final PhaseAccent inhale;
  final PhaseAccent holdIn;
  final PhaseAccent exhale;
  final PhaseAccent holdOut;

  PhaseAccent accentFor(PhaseKind kind) => switch (kind) {
    PhaseKind.inhale => inhale,
    PhaseKind.holdAfterInhale => holdIn,
    PhaseKind.exhale => exhale,
    PhaseKind.holdAfterExhale => holdOut,
  };

  static const light = BreathPalette(
    card: Sunny.white,
    cardShadow: Color(0x14243858),
    heroStart: Sunny.sunSoft,
    heroEnd: Sunny.peachSoft,
    lungOutline: Color(0xFF2F86CC),
    lungBase: Color(0xFFEAF7FF),
    lungFill: Sunny.sky,
    lungFillDeep: Color(0xFF38B2F2),
    airway: Color(0xFF7FC1EE),
    particle: Sunny.skyStrong,
    diaphragm: Sunny.peach,
    diaphragmEdge: Color(0xFFE58A5C),
    diaphragmLabel: Color(0xFFB0532A),
    sunGlow: Color(0xFFFFE6A0),
    boxTrack: Color(0xFFC7D2E5),
    label: Sunny.inkSoft,
    labelActive: Sunny.ink,
    inhale: PhaseAccent(
      soft: Sunny.skySoft,
      accent: Sunny.sky,
      strong: Sunny.skyStrong,
      icon: Icons.arrow_upward_rounded,
    ),
    holdIn: PhaseAccent(
      soft: Sunny.sunSoft,
      accent: Sunny.sun,
      strong: Sunny.sunStrong,
      icon: Icons.pause_rounded,
    ),
    exhale: PhaseAccent(
      soft: Sunny.lavenderSoft,
      accent: Sunny.lavender,
      strong: Sunny.lavenderStrong,
      icon: Icons.arrow_downward_rounded,
    ),
    holdOut: PhaseAccent(
      soft: Sunny.peachSoft,
      accent: Sunny.peach,
      strong: Sunny.peachStrong,
      icon: Icons.pause_rounded,
    ),
  );

  /// Тёмная «ночная» тема — только по явному выбору в настройках.
  static const dark = BreathPalette(
    card: Color(0xFF283152),
    cardShadow: Color(0x33000000),
    heroStart: Color(0xFF3A3A5E),
    heroEnd: Color(0xFF3E3352),
    lungOutline: Color(0xFF8FD3FF),
    lungBase: Color(0xFF2E3C66),
    lungFill: Color(0xFF4FB8F0),
    lungFillDeep: Sunny.sky,
    airway: Color(0xFF7FA9DA),
    particle: Color(0xFFDDF3FF),
    diaphragm: Sunny.peach,
    diaphragmEdge: Color(0xFFE58A5C),
    diaphragmLabel: Sunny.peach,
    sunGlow: Color(0xFF3B3F6B),
    boxTrack: Color(0xFF46527C),
    label: Color(0xFFBCC6E3),
    labelActive: Color(0xFFF2F5FF),
    inhale: PhaseAccent(
      soft: Color(0xFF214A70),
      accent: Sunny.sky,
      strong: Sunny.sky,
      icon: Icons.arrow_upward_rounded,
    ),
    holdIn: PhaseAccent(
      soft: Color(0xFF4D4220),
      accent: Sunny.sun,
      strong: Sunny.sun,
      icon: Icons.pause_rounded,
    ),
    exhale: PhaseAccent(
      soft: Color(0xFF3D3470),
      accent: Sunny.lavender,
      strong: Sunny.lavender,
      icon: Icons.arrow_downward_rounded,
    ),
    holdOut: PhaseAccent(
      soft: Color(0xFF55372B),
      accent: Sunny.peach,
      strong: Sunny.peach,
      icon: Icons.pause_rounded,
    ),
  );

  static BreathPalette of(BuildContext context) =>
      Theme.of(context).extension<BreathPalette>() ?? light;

  @override
  BreathPalette copyWith() => this;

  @override
  BreathPalette lerp(BreathPalette? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return BreathPalette(
      card: l(card, other.card),
      cardShadow: l(cardShadow, other.cardShadow),
      heroStart: l(heroStart, other.heroStart),
      heroEnd: l(heroEnd, other.heroEnd),
      lungOutline: l(lungOutline, other.lungOutline),
      lungBase: l(lungBase, other.lungBase),
      lungFill: l(lungFill, other.lungFill),
      lungFillDeep: l(lungFillDeep, other.lungFillDeep),
      airway: l(airway, other.airway),
      particle: l(particle, other.particle),
      diaphragm: l(diaphragm, other.diaphragm),
      diaphragmEdge: l(diaphragmEdge, other.diaphragmEdge),
      diaphragmLabel: l(diaphragmLabel, other.diaphragmLabel),
      sunGlow: l(sunGlow, other.sunGlow),
      boxTrack: l(boxTrack, other.boxTrack),
      label: l(label, other.label),
      labelActive: l(labelActive, other.labelActive),
      inhale: PhaseAccent.lerp(inhale, other.inhale, t),
      holdIn: PhaseAccent.lerp(holdIn, other.holdIn, t),
      exhale: PhaseAccent.lerp(exhale, other.exhale, t),
      holdOut: PhaseAccent.lerp(holdOut, other.holdOut, t),
    );
  }
}

const _lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Sunny.blue,
  onPrimary: Sunny.white,
  primaryContainer: Sunny.blueSoft,
  onPrimaryContainer: Color(0xFF16316E),
  secondary: Sunny.lavenderStrong,
  onSecondary: Sunny.white,
  secondaryContainer: Sunny.sunSoft,
  onSecondaryContainer: Sunny.ink,
  tertiary: Sunny.peachStrong,
  onTertiary: Sunny.white,
  tertiaryContainer: Sunny.peachSoft,
  onTertiaryContainer: Sunny.ink,
  error: Color(0xFFC62828),
  onError: Sunny.white,
  errorContainer: Color(0xFFFFE1DC),
  onErrorContainer: Color(0xFF5C1A12),
  surface: Sunny.milk,
  onSurface: Sunny.ink,
  onSurfaceVariant: Sunny.inkSoft,
  surfaceContainerLowest: Sunny.white,
  surfaceContainerLow: Color(0xFFFFFCF8),
  surfaceContainer: Color(0xFFFFF4E9),
  surfaceContainerHigh: Color(0xFFFBEFE3),
  surfaceContainerHighest: Color(0xFFF5EADF),
  outline: Color(0xFF7D8CA8),
  outlineVariant: Color(0xFFE3E8F1),
  shadow: Sunny.ink,
  scrim: Color(0xFF243858),
  inverseSurface: Sunny.ink,
  onInverseSurface: Sunny.white,
  inversePrimary: Color(0xFFA9C4FF),
  surfaceTint: Colors.transparent,
);

const _darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF8EB6FF),
  onPrimary: Color(0xFF0E2257),
  primaryContainer: Color(0xFF2B4C9B),
  onPrimaryContainer: Color(0xFFE1E9FF),
  secondary: Sunny.lavender,
  onSecondary: Color(0xFF2A1E5A),
  secondaryContainer: Color(0xFF4D4220),
  onSecondaryContainer: Color(0xFFFFF1C7),
  tertiary: Sunny.peach,
  onTertiary: Color(0xFF4A2412),
  tertiaryContainer: Color(0xFF55372B),
  onTertiaryContainer: Sunny.peachSoft,
  error: Color(0xFFFFB4A9),
  onError: Color(0xFF690005),
  errorContainer: Color(0xFF93000A),
  onErrorContainer: Color(0xFFFFDAD5),
  surface: Color(0xFF1D2340),
  onSurface: Color(0xFFF2F5FF),
  onSurfaceVariant: Color(0xFFBCC6E3),
  surfaceContainerLowest: Color(0xFF283152),
  surfaceContainerLow: Color(0xFF232A49),
  surfaceContainer: Color(0xFF283052),
  surfaceContainerHigh: Color(0xFF2E3759),
  surfaceContainerHighest: Color(0xFF353F64),
  outline: Color(0xFF8C98BC),
  outlineVariant: Color(0xFF3E4970),
  shadow: Colors.black,
  scrim: Colors.black,
  inverseSurface: Color(0xFFF2F5FF),
  onInverseSurface: Color(0xFF1D2340),
  inversePrimary: Sunny.blue,
  surfaceTint: Colors.transparent,
);

ThemeData buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = isDark ? _darkScheme : _lightScheme;
  final palette = isDark ? BreathPalette.dark : BreathPalette.light;

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Roboto',
    visualDensity: VisualDensity.standard,
  );
  // В ThemeData.textTheme нет размеров шрифтов (они подмешиваются позже),
  // поэтому явно объединяем с геометрией Material 3 — иначе стили,
  // переданные в темы компонентов (диалоги, кнопки, списки), остались бы
  // без размера.
  final t = Typography.englishLike2021
      .merge(base.textTheme)
      .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);
  final text = t.copyWith(
    displayLarge: t.displayLarge?.copyWith(fontWeight: FontWeight.w600),
    displayMedium: t.displayMedium?.copyWith(fontWeight: FontWeight.w700),
    displaySmall: t.displaySmall?.copyWith(fontWeight: FontWeight.w600),
    headlineLarge: t.headlineLarge?.copyWith(fontWeight: FontWeight.w700),
    headlineMedium: t.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
    headlineSmall: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
    titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: t.bodyLarge?.copyWith(height: 1.45),
    bodyMedium: t.bodyMedium?.copyWith(height: 1.45),
  );

  const pill = StadiumBorder();
  final buttonText = text.titleMedium?.copyWith(fontWeight: FontWeight.w700);
  final overlay = isDark
      ? SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        )
      : SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: Colors.transparent,
        );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    canvasColor: scheme.surface,
    extensions: [palette],
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(fontSize: 22),
      systemOverlayStyle: overlay,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: palette.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      margin: EdgeInsets.zero,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        minimumSize: const Size(64, 58),
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
        textStyle: buttonText,
        shape: pill,
        elevation: isDark ? 0 : 3,
        shadowColor: scheme.primary.withValues(alpha: 0.45),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        backgroundColor: palette.card,
        minimumSize: const Size(64, 58),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        textStyle: buttonText,
        shape: pill,
        side: BorderSide(
          color: isDark ? scheme.outline : const Color(0xFFC9D4EA),
          width: 1.5,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: scheme.primary,
        minimumSize: const Size(48, 48),
        shape: pill,
        textStyle: text.labelLarge?.copyWith(
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: scheme.onSurface,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: palette.card,
      selectedColor: scheme.primaryContainer,
      checkmarkColor: scheme.primary,
      labelStyle: text.titleSmall?.copyWith(color: scheme.onSurface),
      side: BorderSide(
        color: isDark ? scheme.outline : const Color(0xFFD6DEEC),
      ),
      shape: pill,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      indicatorColor: isDark ? const Color(0xFF214A70) : Sunny.skySoft,
      elevation: 0,
      height: 76,
      labelTextStyle: WidgetStatePropertyAll(
        text.labelMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      iconTheme: WidgetStatePropertyAll(IconThemeData(color: scheme.onSurface)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: palette.card,
      indicatorColor: isDark ? const Color(0xFF214A70) : Sunny.skySoft,
      selectedIconTheme: IconThemeData(color: scheme.onSurface),
      unselectedIconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      selectedLabelTextStyle: text.labelMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
      ),
      unselectedLabelTextStyle: text.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? Colors.white
            : (isDark ? scheme.outline : const Color(0xFF9AA8C2)),
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? scheme.primary
            : (isDark
                  ? scheme.surfaceContainerHighest
                  : const Color(0xFFEDF1F8)),
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? Colors.transparent
            : (isDark ? scheme.outline : const Color(0xFFB8C4DA)),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.onSurfaceVariant,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: scheme.primary,
      inactiveTrackColor: isDark
          ? scheme.surfaceContainerHighest
          : Sunny.blueSoft,
      thumbColor: scheme.primary,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: text.headlineSmall,
      contentTextStyle: text.bodyLarge?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isDark ? scheme.inverseSurface : Sunny.ink,
      contentTextStyle: text.bodyLarge?.copyWith(
        color: isDark ? scheme.onInverseSurface : Colors.white,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.card,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      titleTextStyle: text.titleMedium,
      subtitleTextStyle: text.bodyMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: text.bodyLarge,
    ),
    // Хорошо заметная подсветка фокуса для управления с клавиатуры.
    focusColor: scheme.primary.withValues(alpha: isDark ? 0.3 : 0.18),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
  );
}
