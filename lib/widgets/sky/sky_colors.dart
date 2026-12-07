import 'package:flutter/material.dart';

import '../../models/sky_scene.dart';

/// Il gradiente del cielo per una scena: colore in alto e in basso.
@immutable
class SkyColors {
  const SkyColors(this.top, this.bottom);

  final Color top;
  final Color bottom;

  /// colore a metà schermo, per le barre semplici della modalità lenta
  Color get middle => Color.lerp(top, bottom, 0.5)!;

  static SkyColors lerp(SkyColors a, SkyColors b, double t) => SkyColors(
    Color.lerp(a.top, b.top, t)!,
    Color.lerp(a.bottom, b.bottom, t)!,
  );

  /// Colori per [scene]. Nel tema scuro si parte dagli stessi colori e si
  /// scuriscono, così la scena si riconosce lo stesso (la notte è già scura,
  /// si tocca poco).
  static SkyColors of(SkyScene scene, Brightness brightness) {
    final base = _table[scene.condition]![scene.phase]!;
    if (brightness == Brightness.light) return base;
    final k = scene.phase == DayPhase.night ? 0.2 : 0.5;
    return SkyColors(
      Color.lerp(base.top, Colors.black, k)!,
      Color.lerp(base.bottom, Colors.black, k)!,
    );
  }

  // Giorno: azzurri, più grigi quando il tempo peggiora. Ora dorata: in
  // basso un arancio-rosa, in alto un blu-viola. Notte: blu notte.
  // Il fondo di nebbia e neve resta abbastanza scuro da leggere il testo
  // bianco con l'ombra.
  static const _table = {
    SkyCondition.clear: {
      DayPhase.day: SkyColors(Color(0xFF3A97E0), Color(0xFF8ACBF6)),
      DayPhase.golden: SkyColors(Color(0xFF4C6FB8), Color(0xFFF2A772)),
      DayPhase.night: SkyColors(Color(0xFF07142C), Color(0xFF1F3C6E)),
    },
    SkyCondition.partlyCloudy: {
      DayPhase.day: SkyColors(Color(0xFF4790D4), Color(0xFF9CC8EE)),
      DayPhase.golden: SkyColors(Color(0xFF54709F), Color(0xFFE8A57A)),
      DayPhase.night: SkyColors(Color(0xFF0B172D), Color(0xFF283F63)),
    },
    SkyCondition.cloudy: {
      DayPhase.day: SkyColors(Color(0xFF6684A3), Color(0xFFA9BACB)),
      DayPhase.golden: SkyColors(Color(0xFF6A6F8E), Color(0xFFC49A8A)),
      DayPhase.night: SkyColors(Color(0xFF161F2C), Color(0xFF34425A)),
    },
    SkyCondition.fog: {
      DayPhase.day: SkyColors(Color(0xFF8595A5), Color(0xFFA8B5C1)),
      DayPhase.golden: SkyColors(Color(0xFF8E8A98), Color(0xFFC2A898)),
      DayPhase.night: SkyColors(Color(0xFF232A33), Color(0xFF46505C)),
    },
    SkyCondition.rain: {
      DayPhase.day: SkyColors(Color(0xFF4B6683), Color(0xFF8399AF)),
      DayPhase.golden: SkyColors(Color(0xFF4F5873), Color(0xFF9D8790)),
      DayPhase.night: SkyColors(Color(0xFF101A27), Color(0xFF2B3A4E)),
    },
    SkyCondition.snow: {
      DayPhase.day: SkyColors(Color(0xFF7890AA), Color(0xFFA2B4C7)),
      DayPhase.golden: SkyColors(Color(0xFF8389A6), Color(0xFFC6AAA4)),
      DayPhase.night: SkyColors(Color(0xFF1A2536), Color(0xFF445670)),
    },
    SkyCondition.storm: {
      DayPhase.day: SkyColors(Color(0xFF2B3646), Color(0xFF56657A)),
      DayPhase.golden: SkyColors(Color(0xFF33354A), Color(0xFF6E5E68)),
      DayPhase.night: SkyColors(Color(0xFF090D16), Color(0xFF222B3A)),
    },
  };

  @override
  bool operator ==(Object other) =>
      other is SkyColors && other.top == top && other.bottom == bottom;

  @override
  int get hashCode => Object.hash(top, bottom);
}
