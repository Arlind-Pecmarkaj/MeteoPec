// Avviso pioggia: quando parte la notifica e quando no. Il meteo è la
// risposta vera di Open-Meteo salvata in test/fixtures, con la pioggia dei
// quarti d'ora riscritta a mano; la notifica è finta.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteo_pec/models/city.dart';
import 'package:meteo_pec/models/weather.dart';
import 'package:meteo_pec/services/rain_alert.dart';
import 'package:meteo_pec/services/storage.dart';
import 'package:meteo_pec/services/weather_api.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final fixture = jsonDecode(
    File('test/fixtures/forecast.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final current = DateTime.parse(fixture['current']['time'] as String);
  final offset = Duration(seconds: fixture['utc_offset_seconds'] as int);

  /// la risposta con [mm] nei quarti d'ora a partire da quello in corso
  Map<String, dynamic> withRain(List<double> mm) {
    final json = jsonDecode(jsonEncode(fixture)) as Map<String, dynamic>;
    final m = json['minutely_15'] as Map<String, dynamic>;
    final times = (m['time'] as List).cast<String>();
    final start = times.indexWhere((t) => !DateTime.parse(t).isBefore(current));
    m['precipitation'] = [
      for (var i = 0; i < times.length; i++)
        i >= start && i - start < mm.length ? mm[i - start] : 0.0,
    ];
    return json;
  }

  // 5 minuti dopo l'inizio del quarto d'ora in corso, ora della città
  final cityNow = current.add(const Duration(minutes: 5));

  String? message(List<double> mm) =>
      RainAlert.message(Weather.fromJson(withRain(mm)), now: cityNow);

  test('avvisa se la pioggia arriva entro un\'ora', () {
    // comincia 2 quarti d'ora dopo: tra 25 minuti
    expect(message([0, 0, 0.3, 0.4]), 'Pioggia debole tra 25 min');
  });

  test('non avvisa se piove già, se è lontana o se non piove', () {
    expect(message([0.5, 0.5]), isNull);
    // 6 quarti d'ora dopo: tra 85 minuti, troppo presto per dirlo
    expect(message([0, 0, 0, 0, 0, 0, 0.5]), isNull);
    expect(message([0, 0, 0, 0.05]), isNull);
  });

  group('controllo in background', () {
    final rainy = jsonEncode(withRain([0, 0, 1.5]));
    final api = WeatherApi(
      client: MockClient(
        (_) async => http.Response(
          rainy,
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    // l'istante vero che, nel fuso della città, è [cityNow]
    final instant = DateTime.utc(
      cityNow.year,
      cityNow.month,
      cityNow.day,
      cityNow.hour,
      cityNow.minute,
    ).subtract(offset);

    late List<String> sent;
    late DateTime clock;

    Future<RainAlert> alert(Map<String, Object> saved) async {
      SharedPreferences.setMockInitialValues(saved);
      sent = [];
      clock = instant;
      return RainAlert(
        storage: await Storage.open(),
        api: api,
        notify: (title, body) async => sent.add('$title: $body'),
        clock: () => clock,
      );
    }

    const here = City(
      id: City.hereId,
      name: 'Cesena',
      latitude: 44.14,
      longitude: 12.24,
    );

    test('spento: non scarica e non avvisa', () async {
      final a = await alert({'here': jsonEncode(here.toJson())});
      expect(await a.check(), isNull);
      expect(sent, isEmpty);
    });

    test('acceso: avvisa una volta sola ogni 2 ore', () async {
      final a = await alert({
        RainAlert.enabledKey: true,
        'here': jsonEncode(here.toJson()),
      });
      await a.check();
      expect(sent, ['Cesena: Pioggia moderata tra 25 min']);

      // il controllo dopo, un quarto d'ora più tardi: zitto
      clock = instant.add(const Duration(minutes: 15));
      expect(await a.check(), isNull);
      expect(sent, hasLength(1));
    });

    test('senza posizione usa la città della Home', () async {
      const bologna = City(
        id: 3181928,
        name: 'Bologna',
        latitude: 44.49,
        longitude: 11.34,
      );
      final a = await alert({
        RainAlert.enabledKey: true,
        'cities': jsonEncode([bologna.toJson()]),
        'selected_city': bologna.id,
      });
      await a.check();
      expect(sent.single, startsWith('Bologna: '));
    });
  });
}
