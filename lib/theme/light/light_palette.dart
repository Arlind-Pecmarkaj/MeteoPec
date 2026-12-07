import 'package:flutter/material.dart';

import '../app_palette.dart';

/// Tema chiaro: bianco e azzurro di base, arancio (un po' giallo) per gli
/// accenti. Il testo è quasi nero: il bianco sul vetro chiaro non si legge.
const lightPalette = AppPalette(
  skyTop: Color(0xFF3A97E0),
  skyBottom: Color(0xFF8ACBF6),
  rimLight: Color(0xF2FFFFFF),
  plainStart: Color(0x73FFFFFF), // bianco al 45%
  plainEnd: Color(0x3DFFFFFF), // bianco al 24%
  plainBorder: Color(0x99FFFFFF),
  text: Color(0xFF14171A),
  textSoft: Color(0xB314171A),
  accent: Color(0xFFFFA928),
  sun: Color(0xC0FFB52E),
  cloud: Color(0x8CFFFFFF),
  glow: Color(0x59FFA928),
);
