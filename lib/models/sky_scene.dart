import 'dart:math' as math;

import 'weather.dart';
import 'weather_code.dart';

/// Che tempo disegnare nello sfondo. Più grossolano del codice WMO: per il
/// cielo conta solo cosa si vede.
enum SkyCondition { clear, partlyCloudy, cloudy, fog, rain, snow, storm }

/// Momento della giornata nella città: giorno, ora dorata (intorno ad alba
/// e tramonto) o notte.
enum DayPhase { day, golden, night }

/// La scena dello sfondo, ricavata dal meteo e dall'ora nella città.
///
/// È un oggetto puro, senza Flutter: si costruisce con [SkyScene.from] e si
/// prova nei test passando un'ora qualsiasi.
class SkyScene {
  const SkyScene({
    required this.condition,
    required this.phase,
    this.intensity = 0.5,
    this.sunProgress = 0.5,
  });

  /// scena usata finché non ci sono dati: un cielo sereno di giorno
  static const fallback = SkyScene(
    condition: SkyCondition.clear,
    phase: DayPhase.day,
  );

  final SkyCondition condition;
  final DayPhase phase;

  /// Quanto è forte il fenomeno, da 0 a 1: quante gocce, quanti fiocchi,
  /// quante nuvole.
  final double intensity;

  /// Dove sta il sole tra alba (0) e tramonto (1). Fuori da quell'intervallo
  /// viene tenuto ai bordi.
  final double sunProgress;

  /// quanto prima e dopo alba e tramonto dura l'ora dorata
  static const goldenBefore = Duration(minutes: 20);
  static const goldenAfter = Duration(minutes: 40);

  /// Ricava la scena da [weather]. [cityNow] è l'ora attuale nella città
  /// (vedi [Weather.cityNow]); se manca si usa is_day di Open-Meteo, che però
  /// non distingue l'ora dorata.
  factory SkyScene.from(Weather weather, DateTime? cityNow) {
    final code = weather.current.code;
    final (condition, intensity) = conditionOf(code);

    if (cityNow == null) {
      return SkyScene(
        condition: condition,
        intensity: intensity,
        phase: weather.current.isDay ? DayPhase.day : DayPhase.night,
      );
    }

    // il giorno della previsione che corrisponde a oggi nella città
    final today = weather.daily.firstWhere(
      (d) =>
          d.date.year == cityNow.year &&
          d.date.month == cityNow.month &&
          d.date.day == cityNow.day,
      orElse: () => weather.daily.first,
    );

    return SkyScene(
      condition: condition,
      intensity: intensity,
      phase: phaseAt(cityNow, today.sunrise, today.sunset),
      sunProgress: _progress(cityNow, today.sunrise, today.sunset),
    );
  }

  /// Giorno, ora dorata o notte per l'istante [now], date alba e tramonto
  /// dello stesso giorno.
  static DayPhase phaseAt(DateTime now, DateTime sunrise, DateTime sunset) {
    bool around(DateTime t) =>
        !now.isBefore(t.subtract(goldenBefore)) &&
        now.isBefore(t.add(goldenAfter));
    // al tramonto l'ora dorata viene prima: il sole cala
    bool aroundSunset() =>
        !now.isBefore(sunset.subtract(goldenAfter)) &&
        now.isBefore(sunset.add(goldenBefore));

    if (around(sunrise) || aroundSunset()) return DayPhase.golden;
    if (now.isBefore(sunrise) || !now.isBefore(sunset)) return DayPhase.night;
    return DayPhase.day;
  }

  /// Condizione del cielo e intensità per un codice WMO.
  static (SkyCondition, double) conditionOf(WeatherCode code) =>
      switch (code.value) {
        0 => (SkyCondition.clear, 0.0),
        1 => (SkyCondition.partlyCloudy, 0.25),
        2 => (SkyCondition.partlyCloudy, 0.55),
        3 => (SkyCondition.cloudy, 1.0),
        45 || 48 => (SkyCondition.fog, 0.8),
        51 || 56 => (SkyCondition.rain, 0.15),
        53 => (SkyCondition.rain, 0.25),
        55 || 57 => (SkyCondition.rain, 0.35),
        61 || 66 || 80 => (SkyCondition.rain, 0.4),
        63 || 81 => (SkyCondition.rain, 0.65),
        65 || 67 || 82 => (SkyCondition.rain, 1.0),
        71 || 77 || 85 => (SkyCondition.snow, 0.35),
        73 => (SkyCondition.snow, 0.65),
        75 || 86 => (SkyCondition.snow, 1.0),
        95 => (SkyCondition.storm, 0.8),
        96 || 99 => (SkyCondition.storm, 1.0),
        _ => (SkyCondition.cloudy, 0.6),
      };

  static double _progress(DateTime now, DateTime sunrise, DateTime sunset) {
    final day = sunset.difference(sunrise).inSeconds;
    if (day <= 0) return 0.5;
    final p = now.difference(sunrise).inSeconds / day;
    return math.min(1, math.max(0, p));
  }

  /// true se nella scena qualcosa si muove (e quindi serve l'animazione).
  /// Un sereno di giorno è fermo: niente ridisegni inutili.
  bool get animated =>
      condition != SkyCondition.clear || phase == DayPhase.night;

  @override
  bool operator ==(Object other) =>
      other is SkyScene &&
      other.condition == condition &&
      other.phase == phase &&
      (other.intensity - intensity).abs() < 0.01 &&
      (other.sunProgress - sunProgress).abs() < 0.01;

  @override
  int get hashCode => Object.hash(condition, phase);

  @override
  String toString() => 'SkyScene($condition, $phase, $intensity)';
}
