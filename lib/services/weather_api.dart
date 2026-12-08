import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/air_quality.dart';
import '../models/city.dart';

/// Errore di rete o risposta inattesa, con un messaggio già da mostrare.
class WeatherApiException implements Exception {
  const WeatherApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Accesso a Open-Meteo via HTTP. Non serve una chiave.
///
/// Due servizi:
/// - geocoding-api.open-meteo.com: dal nome alla città con le coordinate
/// - api.open-meteo.com: le previsioni per una coppia di coordinate
///
/// Restituisce il JSON della previsione così com'è (senza trasformarlo in
/// [Weather]) perché è proprio quel testo che si salva in cache.
class WeatherApi {
  WeatherApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 12);

  /// Cerca le città il cui nome inizia con [query]. Lista vuota se non
  /// trova niente.
  Future<List<City>> searchCities(String query) async {
    final uri = Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': query,
      'count': '10',
      'language': 'it',
      'format': 'json',
    });
    final json = await _get(uri);
    final results = json['results'] as List?;
    if (results == null) return const [];
    return results
        .cast<Map<String, dynamic>>()
        // qualche risultato (zone, regioni) arriva senza coordinate
        .where((r) => r['latitude'] != null && r['longitude'] != null)
        .map(City.fromJson)
        .toList();
  }

  /// Previsioni per [city]: meteo attuale, pioggia a quarti d'ora, orario
  /// (da ieri) e 7 giorni.
  Future<Map<String, dynamic>> forecast(City city) {
    final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
      'latitude': city.latitude.toString(),
      'longitude': city.longitude.toString(),
      'current': [
        'temperature_2m',
        'apparent_temperature',
        'relative_humidity_2m',
        'weather_code',
        'wind_speed_10m',
        'pressure_msl',
        'uv_index',
        'is_day',
      ].join(','),
      'hourly': [
        'temperature_2m',
        'weather_code',
        'precipitation_probability',
        'precipitation',
        'wind_speed_10m',
        'is_day',
      ].join(','),
      // pioggia a quarti d'ora per "pioggia tra 20 min": 12 valori coprono
      // le prossime 2 ore anche a metà di un quarto d'ora
      'minutely_15': 'precipitation',
      'forecast_minutely_15': '12',
      'daily': [
        'weather_code',
        'temperature_2m_max',
        'temperature_2m_min',
        'sunrise',
        'sunset',
        'precipitation_probability_max',
        'precipitation_sum',
        'wind_speed_10m_max',
        'uv_index_max',
      ].join(','),
      // orari nel fuso della città, non del telefono
      'timezone': 'auto',
      'forecast_days': '7',
      // anche ieri, per dire "più fresco di ieri"
      'past_days': '1',
    });
    return _get(uri);
  }

  /// Qualità dell'aria e pollini adesso per [city]: un altro servizio di
  /// Open-Meteo, anche questo senza chiave.
  Future<Map<String, dynamic>> airQuality(City city) {
    final uri = Uri.https('air-quality-api.open-meteo.com', '/v1/air-quality', {
      'latitude': city.latitude.toString(),
      'longitude': city.longitude.toString(),
      'current': [
        'european_aqi',
        'pm2_5',
        'pm10',
        'nitrogen_dioxide',
        'ozone',
        ...AirQuality.pollenNames.keys,
      ].join(','),
      'timezone': 'auto',
    });
    return _get(uri);
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(_timeout);
    } catch (_) {
      // niente rete, DNS, timeout: per l'utente è sempre la stessa cosa
      throw const WeatherApiException('Nessuna connessione a internet');
    }
    if (res.statusCode != 200) {
      throw WeatherApiException(
        'Il servizio meteo ha risposto ${res.statusCode}',
      );
    }
    try {
      return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const WeatherApiException('Risposta del servizio meteo non valida');
    }
  }
}
