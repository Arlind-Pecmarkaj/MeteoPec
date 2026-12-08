// La "città" che segue il GPS: quando si cerca, quando si rinomina e cosa
// succede se il permesso manca. Posizione, nome del luogo e rete sono finti.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:meteo_pec/models/city.dart';
import 'package:meteo_pec/services/location.dart';
import 'package:meteo_pec/services/place_api.dart';
import 'package:meteo_pec/services/storage.dart';
import 'package:meteo_pec/services/weather_api.dart';
import 'package:meteo_pec/state/weather_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeLocation extends LocationService {
  /// la posizione, oppure il messaggio d'errore; [allowed] dice se il
  /// permesso c'è già (per la ricerca senza chiedere)
  _FakeLocation(this.answer, {this.allowed = true});

  Object answer;
  bool allowed;
  int asked = 0;

  @override
  Future<LatLng> current() async {
    asked++;
    final a = answer;
    if (a is LatLng) return a;
    throw LocationException(a as String);
  }

  @override
  Future<LatLng?> currentIfAllowed() async =>
      allowed && answer is LatLng ? answer as LatLng : null;
}

class _FakePlaces extends PlaceApi {
  _FakePlaces()
    : super(client: MockClient((_) async => http.Response('', 500)));

  int lookups = 0;

  @override
  Future<({String name, String? region, String? country})?> lookup(
    double latitude,
    double longitude,
  ) async {
    lookups++;
    return (
      name: latitude > 44.3 ? 'Bologna' : 'Cesena',
      region: 'Emilia-Romagna',
      country: 'Italia',
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final forecast = File('test/fixtures/forecast.json').readAsStringSync();
  final api = WeatherApi(
    client: MockClient(
      (_) async => http.Response(
        forecast,
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    ),
  );

  const cesena = LatLng(44.14, 12.24);

  Future<WeatherController> start(
    _FakeLocation location,
    _FakePlaces places, {
    Map<String, Object> saved = const {},
  }) async {
    SharedPreferences.setMockInitialValues(saved);
    final controller = WeatherController(
      api: api,
      storage: await Storage.open(),
      location: location,
      places: places,
    )..init();
    // la posizione e il meteo arrivano senza che init() li aspetti
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return controller;
  }

  test(
    'prima apertura: si chiede la posizione e la Home parte da lì',
    () async {
      final location = _FakeLocation(cesena);
      final c = await start(location, _FakePlaces());

      expect(location.asked, 1);
      expect(c.here?.name, 'Cesena');
      expect(c.here?.isHere, isTrue);
      expect(c.selected, c.here);
      // Roma resta tra i preferiti, la posizione no
      expect(c.cities.map((c) => c.name), ['Roma']);
      expect(c.weatherOf(c.here!).weather, isNotNull);

      // e la si ritrova alla prossima apertura
      final saved = await Storage.open();
      expect(saved.loadHere()?.name, 'Cesena');
    },
  );

  test('permesso negato: si resta su Roma, senza errori', () async {
    final c = await start(
      _FakeLocation('Permesso di posizione negato'),
      _FakePlaces(),
    );
    expect(c.here, isNull);
    expect(c.selected?.name, 'Roma');
    expect(await c.useHere(), 'Permesso di posizione negato');
  });

  test('dopo la prima volta il permesso non si chiede più da solo', () async {
    final location = _FakeLocation(cesena, allowed: false);
    final c = await start(location, _FakePlaces(), saved: {'cities': '[]'});
    expect(location.asked, 0);
    expect(c.here, isNull);
    expect(c.selected, isNull);
  });

  test('aggiornando dalla 0.2 col permesso già dato, la Home va sulla '
      'posizione una volta sola', () async {
    const bologna = City(
      id: 3181928,
      name: 'Bologna',
      latitude: 44.49,
      longitude: 11.34,
    );
    final location = _FakeLocation(cesena);
    final c = await start(
      location,
      _FakePlaces(),
      saved: {'cities': '[${_json(bologna)}]', 'selected_city': bologna.id},
    );
    // nessuna richiesta del permesso: c'era già
    expect(location.asked, 0);
    expect(c.selected?.name, 'Cesena');

    // poi se l'utente sceglie Bologna, ci resta anche se ci si sposta
    c.select(c.cities.single);
    location.answer = const LatLng(44.0, 12.6);
    await c.updateHere();
    expect(c.selected?.name, 'Bologna');
  });

  test('il nome si richiede solo se ci si sposta davvero', () async {
    final location = _FakeLocation(cesena);
    final places = _FakePlaces();
    final c = await start(location, places);
    expect(places.lookups, 1);

    // poche centinaia di metri: stesso posto
    location.answer = const LatLng(44.142, 12.243);
    await c.updateHere();
    expect(places.lookups, 1);
    expect(c.here?.name, 'Cesena');

    // a Bologna: nuovo nome, e la Home (che mostrava la posizione) segue
    location.answer = const LatLng(44.49, 11.34);
    await c.updateHere();
    expect(places.lookups, 2);
    expect(c.here?.name, 'Bologna');
    expect(c.selected?.name, 'Bologna');
  });

  test('togliendo tutte le città resta la posizione', () async {
    final c = await start(_FakeLocation(cesena), _FakePlaces());
    final roma = c.cities.single;
    c.select(roma);
    c.remove(roma);
    expect(c.cities, isEmpty);
    expect(c.selected?.id, City.hereId);
  });
}

String _json(City c) => jsonEncode(c.toJson());
