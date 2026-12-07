import 'package:flutter/material.dart';

import '../app_palette.dart';

/// Tema chiaro: bianco e azzurro di base, arancio (un po' giallo) per gli
/// accenti. Il testo è bianco come nel tema scuro, con un'ombra blu notte
/// sotto: senza, sull'azzurro chiaro e sul vetro non si leggerebbe.
const lightPalette = AppPalette(
  skyTop: Color(0xFF3A97E0),
  skyBottom: Color(0xFF8ACBF6),
  rimLight: Color(0xF2FFFFFF),
  plainStart: Color(0x4DFFFFFF), // bianco al 30%
  plainEnd: Color(0x24FFFFFF), // bianco al 14%
  plainBorder: Color(0x99FFFFFF),
  text: Color(0xFFFFFFFF),
  textSoft: Color(0xE6FFFFFF), // 90%: più trasparente si perde sul vetro
  accent: Color(0xFFFFA928),
  sun: Color(0xC0FFB52E),
  cloud: Color(0x8CFFFFFF),
  glow: Color(0x59FFA928),
  textShadows: [
    // alone morbido: scurisce lo sfondo attorno alle lettere
    Shadow(color: Color(0x800A2A4A), blurRadius: 8),
    // ombra stretta appena sotto: dà il bordo alle lettere piccole
    Shadow(color: Color(0x660A2A4A), offset: Offset(0, 1), blurRadius: 2),
  ],
);
