// Qualità dell'aria: lettura della risposta vera (test/fixtures/air.json,
// Roma), livelli dell'indice, pollini, e che il meteo si veda anche se il
// servizio dell'aria non risponde.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteo_pec/models/air_quality.dart';
import 'package:meteo_pec/services/storage.dart';
import 'package:meteo_pec/services/weather_api.dart';
import 'package:meteo_pec/state/weather_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final airJson = File('test/fixtures/air.json').readAsStringSync();
  final forecast = File('test/fixtures/forecast.json').readAsStringSync();
  final air = jsonDecode(airJson) as Map<String, dynamic>;

  test('si legge la risposta di Open-Meteo', () {
    final a = AirQuality.fromJson(air);
    expect(a.aqi, greaterThanOrEqualTo(0));
    expect(a.pm25, isNotNull);
    expect(a.no2, isNotNull);
    // Roma è in Europa: i pollini ci sono (a dicembre tutti a zero)
    expect(a.pollen, isNotNull);
    expect(a.pollen!.keys, contains('graminacee'));
  });

  test('i livelli dell\'indice europeo', () {
    expect(AqiLevel.of(0), AqiLevel.good);
    expect(AqiLevel.of(19), AqiLevel.good);
    expect(AqiLevel.of(20), AqiLevel.fair);
    expect(AqiLevel.of(63), AqiLevel.poor);
    expect(AqiLevel.of(99), AqiLevel.veryPoor);
    expect(AqiLevel.of(100), AqiLevel.extremelyPoor);
    expect(AqiLevel.of(400), AqiLevel.extremelyPoor);
  });

  test('pollini: solo quelli presenti, dal più forte', () {
    final json = jsonDecode(airJson) as Map<String, dynamic>;
    final c = json['current'] as Map<String, dynamic>;
    c['grass_pollen'] = 80.0;
    c['olive_pollen'] = 4.0;
    c['birch_pollen'] = 0.4;
    final a = AirQuality.fromJson(json);
    expect(a.pollenNow, [
      ('graminacee', PollenLevel.high),
      ('olivo', PollenLevel.low),
    ]);
  });

  test('fuori dall\'Europa i pollini non ci sono', () {
    final json = jsonDecode(airJson) as Map<String, dynamic>;
    final c = json['current'] as Map<String, dynamic>;
    for (final k in AirQuality.pollenNames.keys) {
      c[k] = null;
    }
    expect(AirQuality.fromJson(json).pollen, isNull);
  });

  Future<WeatherController> start({required bool airWorks}) async {
    SharedPreferences.setMockInitialValues({});
    final client = MockClient((req) async {
      if (req.url.host.startsWith('air-quality')) {
        return airWorks
            ? http.Response(
                airJson,
                200,
                headers: {'content-type': 'application/json; charset=utf-8'},
              )
            : http.Response('', 503);
      }
      return http.Response(
        forecast,
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final storage = await Storage.open();
    final c = WeatherController(
      api: WeatherApi(client: client),
      storage: storage,
    )..init();
    await c.refreshAll();
    return c;
  }

  test('l\'aria arriva col meteo e resta salvata', () async {
    final c = await start(airWorks: true);
    final roma = c.selected!;
    expect(c.weatherOf(roma).air, isNotNull);
    expect((await Storage.open()).loadAir(roma.id), isNotNull);
  });

  test(
    'se il servizio dell\'aria non risponde, il meteo c\'è lo stesso',
    () async {
      final c = await start(airWorks: false);
      final state = c.weatherOf(c.selected!);
      expect(state.weather, isNotNull);
      expect(state.error, isNull);
      expect(state.air, isNull);
    },
  );
}
