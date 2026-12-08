import 'dart:convert';

import 'package:http/http.dart' as http;

/// Il nome di un luogo dalle coordinate (reverse geocoding), per la
/// "città" che segue il GPS. Open-Meteo non lo fa: si usa Nominatim di
/// OpenStreetMap, gratis e senza chiave.
///
/// Le regole di Nominatim chiedono un User-Agent che dica chi è l'app e al
/// massimo una richiesta al secondo: l'app ne fa una solo quando la
/// posizione cambia di qualche chilometro.
class PlaceApi {
  PlaceApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 10);

  /// Nome del comune, regione e paese, in italiano. null se non si trova
  /// (in mare, senza rete): allora si mostra "La tua posizione".
  Future<({String name, String? region, String? country})?> lookup(
    double latitude,
    double longitude,
  ) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': latitude.toStringAsFixed(4),
      'lon': longitude.toStringAsFixed(4),
      // 10: il livello del comune, non la via
      'zoom': '10',
      'accept-language': 'it',
    });
    try {
      final res = await _client
          .get(uri, headers: {'User-Agent': 'MeteoPec (app meteo Flutter)'})
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
      final a = (json['address'] as Map?) ?? const {};
      final name =
          a['city'] ??
          a['town'] ??
          a['village'] ??
          a['municipality'] ??
          json['name'];
      if (name is! String || name.isEmpty) return null;
      return (
        name: name,
        region: a['state'] as String?,
        country: a['country'] as String?,
      );
    } catch (_) {
      return null;
    }
  }
}
