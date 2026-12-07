import 'package:flutter/material.dart';

import '../app_palette.dart';

/// Tema scuro: stessa struttura di quello chiaro, ma con il nero
/// al posto del bianco nello sfondo e nel velo dei pannelli.
const darkPalette = AppPalette(
  skyTop: Color(0xFF06121F),
  skyBottom: Color(0xFF1D5E94),
  glassStart: Color(0x4D000000), // nero al 30%
  glassEnd: Color(0x1A000000), // nero al 10%
  rimLight: Color(0xC8FFFFFF),
  text: Color(0xFFFFFFFF),
  textSoft: Color(0xB3FFFFFF),
  accent: Color(0xFFFFA928),
  sun: Color(0x8CFFB52E),
  cloud: Color(0x408ACBF6),
  glow: Color(0x40FFA928),
);
