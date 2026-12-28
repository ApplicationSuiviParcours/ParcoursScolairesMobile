import 'package:flutter/material.dart';

/// Gris neutres, les mêmes que sur le site web.
class Gris {
  static const g50 = Color(0xFFF9FAFB);
  static const g100 = Color(0xFFF3F4F6);
  static const g200 = Color(0xFFE5E7EB);
  static const g300 = Color(0xFFD1D5DB);
  static const g400 = Color(0xFF9CA3AF);
  static const g500 = Color(0xFF6B7280);
  static const g600 = Color(0xFF4B5563);
  static const g700 = Color(0xFF374151);
  static const g800 = Color(0xFF1F2937);
  static const g900 = Color(0xFF111827);
  static const g950 = Color(0xFF030712);
}

/// Design de l'application, le même que le site : fond gris clair, cartes blanches bordées,
/// une seule couleur (celle de l'école), Inter pour le texte et Manrope pour les titres, mode sombre.
class AppTheme {
  /// Couleur de GEST'PARC tant que l'école n'est pas connue : nuance 600 (claire) et 400 (sombre).
  static const couleurClaire = Color(0xFF3961D3);
  static const couleurSombre = Color(0xFF79A1FE);

  static const fondClair = Gris.g100;
  static const fondSombre = Color(0xFF0A0D12);
  static const carteSombre = Color(0xFF161B22);

  static const titres = 'Manrope';

  static ThemeData clair({Color principale = couleurClaire}) => _theme(Brightness.light, principale, principale);

  static ThemeData sombre({Color principale = couleurClaire, Color texte = couleurSombre}) => _theme(Brightness.dark, texte, principale);

  /// [accent] : textes, icônes, éléments choisis ; [bouton] : fond des boutons principaux.
  static ThemeData _theme(Brightness luminosite, Color accent, Color bouton) {
    final sombre = luminosite == Brightness.dark;
    final fond = sombre ? fondSombre : fondClair;
    final carte = sombre ? carteSombre : Colors.white;
    final texte = sombre ? Gris.g100 : Gris.g900;
    final doux = sombre ? Gris.g400 : Gris.g500;
    final bord = sombre ? Colors.white.withValues(alpha: 0.1) : Gris.g200;
    final contour = sombre ? Colors.white.withValues(alpha: 0.15) : Gris.g300;
    final champ = sombre ? Colors.white.withValues(alpha: 0.05) : Colors.white;
    const rouge = Color(0xFFDC2626);

    final schema = ColorScheme.fromSeed(seedColor: bouton, brightness: luminosite).copyWith(
      primary: accent,
      onPrimary: sombre ? Gris.g950 : Colors.white,
      primaryContainer: accent.withValues(alpha: sombre ? 0.15 : 0.1),
      onPrimaryContainer: accent,
      secondary: accent,
      onSecondary: sombre ? Gris.g950 : Colors.white,
      surface: carte,
      onSurface: texte,
      onSurfaceVariant: doux,
      surfaceContainerLowest: carte,
      surfaceContainerLow: carte,
      surfaceContainer: sombre ? Colors.white.withValues(alpha: 0.04) : Gris.g50,
      surfaceContainerHigh: sombre ? Colors.white.withValues(alpha: 0.06) : Gris.g100,
      surfaceContainerHighest: sombre ? Colors.white.withValues(alpha: 0.08) : Gris.g100,
      surfaceTint: Colors.transparent,
      outline: contour,
      outlineVariant: bord,
      error: sombre ? const Color(0xFFF87171) : rouge,
    );

    final base = ThemeData(useMaterial3: true, brightness: luminosite, fontFamily: 'Inter');
    final textes = base.textTheme
        .apply(bodyColor: texte, displayColor: texte, fontFamily: 'Inter')
        .copyWith(
          displayLarge: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 32, color: texte, letterSpacing: -0.5),
          displayMedium: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 28, color: texte, letterSpacing: -0.5),
          displaySmall: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 26, color: texte, letterSpacing: -0.4),
          headlineLarge: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 26, color: texte, letterSpacing: -0.4),
          headlineMedium: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 22, color: texte, letterSpacing: -0.3),
          headlineSmall: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 20, color: texte, letterSpacing: -0.2),
          titleLarge: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 18, color: texte),
          titleMedium: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 16, color: texte),
          titleSmall: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14, color: texte),
          bodyLarge: TextStyle(fontFamily: 'Inter', fontSize: 16, color: texte),
          bodyMedium: TextStyle(fontFamily: 'Inter', fontSize: 14, color: doux),
          bodySmall: TextStyle(fontFamily: 'Inter', fontSize: 12, color: doux),
          labelLarge: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14),
          labelMedium: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w500, fontSize: 12, color: doux),
          labelSmall: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w500, fontSize: 11, color: doux),
        );

    final rond = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: bord));
    OutlineInputBorder cadre(Color c, [double l = 1]) => OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c, width: l));
    const tailleBouton = Size(64, 48);
    const texteBouton = TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 15);

    return base.copyWith(
      colorScheme: schema,
      scaffoldBackgroundColor: fond,
      canvasColor: fond,
      textTheme: textes,
      primaryTextTheme: textes,
      dividerColor: bord,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: fond,
        surfaceTintColor: Colors.transparent,
        foregroundColor: texte,
        iconTheme: IconThemeData(color: texte),
        titleTextStyle: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 20, color: texte, letterSpacing: -0.2),
      ),
      cardTheme: CardThemeData(color: carte, elevation: 0, margin: EdgeInsets.zero, shape: rond, clipBehavior: Clip.antiAlias, surfaceTintColor: Colors.transparent),
      dividerTheme: DividerThemeData(color: bord, thickness: 1, space: 1),
      iconTheme: IconThemeData(color: doux),
      listTileTheme: ListTileThemeData(iconColor: doux, textColor: texte, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: bouton,
          foregroundColor: Colors.white,
          disabledBackgroundColor: bouton.withValues(alpha: 0.4),
          disabledForegroundColor: Colors.white70,
          minimumSize: tailleBouton,
          shape: const StadiumBorder(),
          textStyle: texteBouton,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: bouton,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: tailleBouton,
          shape: const StadiumBorder(),
          textStyle: texteBouton,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: sombre ? Gris.g200 : Gris.g700,
          backgroundColor: champ,
          side: BorderSide(color: contour),
          minimumSize: tailleBouton,
          shape: const StadiumBorder(),
          textStyle: texteBouton,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: accent, shape: const StadiumBorder(), textStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14)),
      ),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(foregroundColor: texte)),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: bouton,
        foregroundColor: Colors.white,
        elevation: 2,
        highlightElevation: 4,
        shape: const StadiumBorder(),
        extendedTextStyle: texteBouton,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: champ,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: cadre(contour),
        enabledBorder: cadre(contour),
        focusedBorder: cadre(accent, 2),
        errorBorder: cadre(schema.error),
        focusedErrorBorder: cadre(schema.error, 2),
        disabledBorder: cadre(bord),
        labelStyle: TextStyle(color: doux, fontSize: 14),
        floatingLabelStyle: TextStyle(color: accent, fontWeight: FontWeight.w500),
        hintStyle: TextStyle(color: sombre ? Gris.g600 : Gris.g400, fontSize: 14),
        prefixIconColor: doux,
        suffixIconColor: doux,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: champ,
        selectedColor: accent.withValues(alpha: sombre ? 0.18 : 0.1),
        side: BorderSide(color: bord),
        shape: const StadiumBorder(),
        labelStyle: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500, color: texte),
        checkmarkColor: accent,
        showCheckmark: false,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: accent.withValues(alpha: sombre ? 0.18 : 0.1),
          selectedForegroundColor: accent,
          side: BorderSide(color: contour),
          textStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w500, fontSize: 13),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: accent,
        unselectedLabelColor: doux,
        indicatorColor: accent,
        dividerColor: bord,
        labelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14),
        unselectedLabelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w500, fontSize: 14),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: sombre ? Gris.g800 : Gris.g900,
        contentTextStyle: const TextStyle(fontFamily: 'Inter', color: Colors.white, fontSize: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: carte,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: TextStyle(fontFamily: titres, fontWeight: FontWeight.w700, fontSize: 18, color: texte),
        contentTextStyle: TextStyle(fontFamily: 'Inter', fontSize: 14, color: sombre ? Gris.g300 : Gris.g600, height: 1.45),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: carte,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: carte,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: bord)),
        textStyle: TextStyle(fontFamily: 'Inter', fontSize: 14, color: texte),
      ),
      drawerTheme: DrawerThemeData(backgroundColor: carte, surfaceTintColor: Colors.transparent),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent, linearTrackColor: bord, circularTrackColor: Colors.transparent),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((e) => e.contains(WidgetState.selected) ? Colors.white : (sombre ? Gris.g400 : Colors.white)),
        trackColor: WidgetStateProperty.resolveWith((e) => e.contains(WidgetState.selected) ? bouton : (sombre ? Colors.white.withValues(alpha: 0.15) : Gris.g300)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((e) => e.contains(WidgetState.selected) ? bouton : Colors.transparent),
        side: BorderSide(color: contour, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      radioTheme: RadioThemeData(fillColor: WidgetStateProperty.resolveWith((e) => e.contains(WidgetState.selected) ? accent : contour)),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: carte,
        surfaceTintColor: Colors.transparent,
        indicatorColor: accent.withValues(alpha: sombre ? 0.18 : 0.1),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((e) => TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              fontWeight: e.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
              color: e.contains(WidgetState.selected) ? accent : doux,
            )),
        iconTheme: WidgetStateProperty.resolveWith((e) => IconThemeData(size: 24, color: e.contains(WidgetState.selected) ? accent : doux)),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        shape: const Border(),
        collapsedShape: const Border(),
        iconColor: doux,
        collapsedIconColor: doux,
        textColor: texte,
        collapsedTextColor: texte,
      ),
      datePickerTheme: DatePickerThemeData(backgroundColor: carte, surfaceTintColor: Colors.transparent),
      timePickerTheme: TimePickerThemeData(backgroundColor: carte),
    );
  }
}
