import 'dart:ui' show Color;

/// I sei livelli dell'indice europeo della qualità dell'aria (EAQI), con i
/// colori dell'Agenzia europea dell'ambiente. L'indice è quello del
/// peggiore tra gli inquinanti: basta l'ozono alto per renderla scadente.
enum AqiLevel {
  good('Buona', 'Aria pulita, ottima per stare all\'aperto', Color(0xFF50F0E6)),
  fair('Discreta', 'Va bene per tutti', Color(0xFF50CCAA)),
  moderate(
    'Moderata',
    'Chi è sensibile limiti gli sforzi all\'aperto',
    Color(0xFFF0E641),
  ),
  poor('Scadente', 'Meglio ridurre lo sport all\'aperto', Color(0xFFFF5050)),
  veryPoor('Molto scadente', 'Evita gli sforzi all\'aperto', Color(0xFF960032)),
  extremelyPoor('Pessima', 'Resta al chiuso se puoi', Color(0xFF7D2181));

  const AqiLevel(this.label, this.advice, this.color);

  final String label;
  final String advice;
  final Color color;

  /// ogni livello copre 20 punti; da 100 in su è sempre "pessima"
  static const step = 20;

  static AqiLevel of(int aqi) =>
      values[(aqi ~/ step).clamp(0, values.length - 1)];
}

/// Quanto polline c'è, in granuli per metro cubo. Le soglie sono una
/// semplificazione (ogni pianta avrebbe le sue), ma bastano a dire se
/// oggi è il caso di prendere l'antistaminico.
enum PollenLevel {
  low('bassa'),
  medium('media'),
  high('alta');

  const PollenLevel(this.label);
  final String label;

  /// null sotto 1 granulo: non lo si nomina
  static PollenLevel? of(double grains) {
    if (grains < 1) return null;
    if (grains < 10) return low;
    if (grains < 50) return medium;
    return high;
  }
}

/// Qualità dell'aria adesso, dal servizio air-quality di Open-Meteo
/// (modello CAMS di Copernicus). I valori sono in µg/m³.
class AirQuality {
  const AirQuality({
    required this.time,
    required this.aqi,
    this.pm25,
    this.pm10,
    this.no2,
    this.ozone,
    this.pollen,
  });

  final DateTime time;

  /// indice europeo: 0 aria perfetta, oltre 100 pessima
  final int aqi;
  final double? pm25;
  final double? pm10;
  final double? no2;
  final double? ozone;

  /// granuli per pianta (nome italiano), null fuori dall'Europa dove il
  /// modello dei pollini non arriva
  final Map<String, double>? pollen;

  AqiLevel get level => AqiLevel.of(aqi);

  /// I pollini presenti, dal più forte: "graminacee alta, olivo bassa".
  /// Vuota se non ce ne sono (d'inverno quasi sempre).
  List<(String, PollenLevel)> get pollenNow {
    final list = <(String, PollenLevel, double)>[
      for (final MapEntry(:key, :value) in (pollen ?? const {}).entries)
        if (PollenLevel.of(value) case final level?) (key, level, value),
    ]..sort((a, b) => b.$3.compareTo(a.$3));
    return [for (final (name, level, _) in list) (name, level)];
  }

  /// nomi delle piante nella risposta di Open-Meteo
  static const pollenNames = {
    'alder_pollen': 'ontano',
    'birch_pollen': 'betulla',
    'grass_pollen': 'graminacee',
    'mugwort_pollen': 'artemisia',
    'olive_pollen': 'olivo',
    'ragweed_pollen': 'ambrosia',
  };

  /// Legge la risposta di /v1/air-quality (vedi WeatherApi.airQuality).
  /// Lancia se manca l'indice: senza, il pannello non ha senso.
  factory AirQuality.fromJson(Map<String, dynamic> json) {
    final c = json['current'] as Map<String, dynamic>;
    double? d(String key) => (c[key] as num?)?.toDouble();
    final pollen = <String, double>{
      // `?`: la pianta si salta se il valore è null
      for (final MapEntry(:key, :value) in pollenNames.entries) value: ?d(key),
    };
    return AirQuality(
      time: DateTime.parse(c['time'] as String),
      aqi: (c['european_aqi'] as num).round(),
      pm25: d('pm2_5'),
      pm10: d('pm10'),
      no2: d('nitrogen_dioxide'),
      ozone: d('ozone'),
      // tutti null: il servizio non copre la zona
      pollen: pollen.isEmpty ? null : pollen,
    );
  }
}
