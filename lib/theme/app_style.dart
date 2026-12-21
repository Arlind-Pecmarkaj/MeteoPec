import 'package:flutter/material.dart';

import 'app_dimensions.dart';
import 'app_palette.dart';

/// Palette e dimensioni di un tema, agganciate al ThemeData.
/// Nei widget si legge con `AppStyle.of(context)`.
class AppStyle extends ThemeExtension<AppStyle> {
  const AppStyle({
    required this.brightness,
    required this.palette,
    required this.dims,
    this.simple = false,
  });

  /// light: sfondo chiaro, testo scuro. dark: il contrario.
  final Brightness brightness;
  final AppPalette palette;
  final AppDimensions dims;

  /// modalità telefono lento: niente vetro con rifrazione, niente sfocature,
  /// solo pannelli semplici semitrasparenti
  final bool simple;

  static AppStyle of(BuildContext context) =>
      Theme.of(context).extension<AppStyle>()!;

  ThemeData themeData() {
    final c = palette.text;
    final s = palette.textShadows;
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.skyTop,
        brightness: brightness,
        primary: palette.accent,
      ),
      scaffoldBackgroundColor: palette.skyTop,
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontSize: dims.tempSize,
          fontWeight: FontWeight.w200,
          color: c,
          shadows: s,
          height: 1,
        ),
        titleLarge: TextStyle(
          fontSize: dims.titleSize,
          fontWeight: FontWeight.w500,
          color: c,
          shadows: s,
        ),
        titleMedium: TextStyle(
          fontSize: dims.headingSize,
          fontWeight: FontWeight.w600,
          color: c,
          shadows: s,
        ),
        bodyLarge: TextStyle(
          fontSize: dims.headingSize - 1,
          color: c,
          shadows: s,
        ),
        bodyMedium: TextStyle(fontSize: dims.bodySize, color: c, shadows: s),
        labelMedium: TextStyle(
          fontSize: dims.labelSize,
          letterSpacing: 0.6,
          fontWeight: FontWeight.w600,
          color: palette.textSoft,
          shadows: s,
        ),
        // note piccole (unità di misura, fonti): senza questo Flutter usa il
        // suo colore di base, scuro nel tema chiaro
        labelSmall: TextStyle(
          fontSize: dims.labelSize - 1,
          color: palette.textSoft,
          shadows: s,
        ),
      ),
      // le icone prendono le stesse ombre del testo
      iconTheme: IconThemeData(color: c, shadows: s),
      extensions: [this],
    );
  }

  @override
  AppStyle copyWith({
    Brightness? brightness,
    AppPalette? palette,
    AppDimensions? dims,
    bool? simple,
  }) => AppStyle(
    brightness: brightness ?? this.brightness,
    palette: palette ?? this.palette,
    dims: dims ?? this.dims,
    simple: simple ?? this.simple,
  );

  // i temi si scambiano di colpo, senza interpolazione
  @override
  AppStyle lerp(AppStyle? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension AppStyleContext on BuildContext {
  AppStyle get style => AppStyle.of(this);
}
