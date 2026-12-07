import 'package:flutter/material.dart';

/// I colori di un tema. Ogni tema (light, dark) ne definisce una versione.
class AppPalette {
  const AppPalette({
    required this.skyTop,
    required this.skyBottom,
    required this.rimLight,
    required this.plainStart,
    required this.plainEnd,
    required this.plainBorder,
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

  /// luce sul bordo della lente che indica la voce selezionata
  final Color rimLight;

  /// pannelli della modalità telefono lento: un velo semplice, senza
  /// sfocatura né rifrazione. Va dall'angolo in alto a sinistra a quello opposto.
  final Color plainStart;
  final Color plainEnd;
  final Color plainBorder;

  /// testo e icone
  final Color text;
  final Color textSoft;

  /// l'arancio: icone in evidenza, interruttori
  final Color accent;

  /// macchie colorate dello sfondo
  final Color sun;
  final Color cloud;
  final Color glow;
}
