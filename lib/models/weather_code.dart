import 'package:flutter/material.dart';

/// Codice meteo WMO, quello che usa Open-Meteo nel campo weather_code.
/// Da qui si ricavano la descrizione in italiano e l'icona.
/// Tabella: https://open-meteo.com/en/docs (sezione "WMO Weather interpretation codes")
class WeatherCode {
  const WeatherCode(this.value);

  final int value;

  String get description => switch (value) {
    0 => 'Sereno',
    1 => 'Prevalentemente sereno',
    2 => 'Poco nuvoloso',
    3 => 'Nuvoloso',
    45 || 48 => 'Nebbia',
    51 || 53 || 55 => 'Pioviggine',
    56 || 57 => 'Pioviggine gelata',
    61 => 'Pioggia leggera',
    63 => 'Pioggia',
    65 => 'Pioggia forte',
    66 || 67 => 'Pioggia gelata',
    71 => 'Neve leggera',
    73 => 'Neve',
    75 => 'Neve forte',
    77 => 'Nevischio',
    80 || 81 => 'Rovesci',
    82 => 'Rovesci forti',
    85 || 86 => 'Rovesci di neve',
    95 => 'Temporale',
    96 || 99 => 'Temporale con grandine',
    _ => 'Sconosciuto',
  };

  /// Icona per il codice. Di notte sereno e poco nuvoloso diventano la luna.
  IconData icon({bool isDay = true}) => switch (value) {
    0 || 1 => isDay ? Icons.wb_sunny_rounded : Icons.nightlight_round,
    2 => isDay ? Icons.wb_cloudy_rounded : Icons.nights_stay_rounded,
    3 => Icons.cloud_rounded,
    45 || 48 => Icons.foggy,
    >= 51 && <= 67 => Icons.water_drop_rounded,
    >= 80 && <= 82 => Icons.umbrella_rounded,
    >= 71 && <= 77 || 85 || 86 => Icons.ac_unit_rounded,
    >= 95 => Icons.thunderstorm_rounded,
    _ => Icons.help_outline_rounded,
  };

  /// sole pieno: l'icona si colora d'arancio
  bool get isSunny => value <= 1;

  /// neve, nevischio o rovesci di neve
  bool get isSnow => (value >= 71 && value <= 77) || value == 85 || value == 86;
}
