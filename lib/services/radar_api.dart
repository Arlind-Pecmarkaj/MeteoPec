import 'dart:convert';

import 'package:http/http.dart' as http;

import 'weather_api.dart';

/// Un'immagine del radar: l'ora a cui si riferisce e l'indirizzo delle
/// sue mattonelle (tiles) per la mappa.
class RadarFrame {
  const RadarFrame({required this.time, required this.tileUrl});

  final DateTime time;

  /// con {z}/{x}/{y} da riempire, come vuole flutter_map
  final String tileUrl;
}

/// Radar delle precipitazioni di RainViewer. Gratis e senza chiave.
///
/// L'elenco delle immagini (le ultime 2 ore, una ogni 10 minuti) arriva da
/// weather-maps.json; ogni immagine è poi una serie di mattonelle 256×256
/// come quelle delle mappe.
class RadarApi {
  RadarApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _timeout = Duration(seconds: 12);

  /// Lo zoom più alto che RainViewer serve gratis: oltre restituisce
  /// un'immagine con scritto "Zoom Level Not Supported". La mappa può
  /// ingrandire di più, le mattonelle del radar vengono allargate.
  static const maxZoom = 7;

  /// Le immagini del radar dalla più vecchia alla più recente.
  Future<List<RadarFrame>> frames() async {
    final uri = Uri.https('api.rainviewer.com', '/public/weather-maps.json');
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(_timeout);
    } catch (_) {
      throw const WeatherApiException('Nessuna connessione a internet');
    }
    if (res.statusCode != 200) {
      throw WeatherApiException('Il radar ha risposto ${res.statusCode}');
    }
    try {
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map;
      final host = json['host'] as String;
      final past = (json['radar'] as Map)['past'] as List;
      return [
        for (final f in past.cast<Map>())
          RadarFrame(
            time: DateTime.fromMillisecondsSinceEpoch(
              (f['time'] as num).toInt() * 1000,
            ),
            // 256 px, colori "Universal Blue" (2), contorni lisci e neve (1_1)
            tileUrl: '$host${f['path']}/256/{z}/{x}/{y}/2/1_1.png',
          ),
      ];
    } catch (_) {
      throw const WeatherApiException('Risposta del radar non valida');
    }
  }
}
