/// Una città: arriva dal geocoding di Open-Meteo e viene salvata tra i
/// preferiti. L'id è quello di Open-Meteo, così la stessa città cercata due
/// volte non finisce doppia nella lista.
class City {
  const City({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    this.region,
    this.country,
  });

  /// id della "città" che segue il GPS. Gli id di Open-Meteo sono tutti
  /// positivi, quindi 0 non si confonde con una città vera.
  static const hereId = 0;

  final int id;
  final String name;
  final double latitude;
  final double longitude;

  /// regione o provincia (admin1 nel geocoding), può mancare
  final String? region;
  final String? country;

  /// "Lazio, Italia": la riga sotto il nome nei risultati di ricerca
  /// la posizione del telefono, non una città scelta
  bool get isHere => id == hereId;

  String get subtitle =>
      [region, country].where((s) => s != null && s.isNotEmpty).join(', ');

  factory City.fromJson(Map<String, dynamic> json) => City(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String,
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    // il geocoding usa admin1, il salvataggio locale region: vanno bene entrambi
    region: (json['region'] ?? json['admin1']) as String?,
    country: json['country'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'latitude': latitude,
    'longitude': longitude,
    'region': region,
    'country': country,
  };

  @override
  bool operator ==(Object other) => other is City && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
