import 'package:flutter/material.dart';

/// I colori di un tema. Ogni tema (light, dark) ne definisce una versione.
class AppPalette {
  const AppPalette({
    required this.skyTop,
    required this.skyBottom,
    required this.glassStart,
    required this.glassEnd,
    required this.rimLight,
    required this.text,
    required this.textSoft,
    required this.accent,
    required this.sun,
    required this.cloud,
    required this.glow,
  });

  /// gradiente dello sfondo, dall'alto al basso
  final Color skyTop;
  final Color skyBottom;

  /// velo dei pannelli di vetro, dall'angolo in alto a sinistra a quello opposto
  final Color glassStart;
  final Color glassEnd;

  /// luce che corre lungo il bordo del vetro, più forte in alto a sinistra
  final Color rimLight;

  final Color text;
  final Color textSoft;

  /// l'arancio: lente della barra, icone in evidenza, interruttori
  final Color accent;

  /// macchie colorate dello sfondo
  final Color sun;
  final Color cloud;
  final Color glow;
}
