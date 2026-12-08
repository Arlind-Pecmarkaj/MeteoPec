import 'package:flutter/widgets.dart';

import '../models/city.dart';
import '../models/units.dart';
import '../models/weather.dart';
import '../services/storage.dart';
import '../services/weather_api.dart';

/// Stato del meteo di una città: i dati (anche vecchi, dalla cache), se è in
/// corso un aggiornamento e l'eventuale errore dell'ultimo tentativo.
class CityWeather {
  const CityWeather({this.weather, this.loading = false, this.error});

  final Weather? weather;
  final bool loading;
  final String? error;

  CityWeather copyWith({Weather? weather, bool? loading, String? error}) =>
      CityWeather(
        weather: weather ?? this.weather,
        loading: loading ?? this.loading,
        error: error,
      );
}

/// Il cuore dell'app: tiene le città preferite, quella selezionata e il meteo
/// di ognuna. Le pagine lo leggono con `WeatherScope.of(context)` e si
/// ridisegnano da sole quando chiama notifyListeners().
///
/// Parla con [WeatherApi] per scaricare e con [Storage] per salvare: le
/// pagine non toccano mai né la rete né il disco.
class WeatherController extends ChangeNotifier {
  WeatherController({required this._api, required this._storage});

  final WeatherApi _api;
  final Storage _storage;
  WeatherApi get api => _api;

  /// dopo quanto tempo un dato si considera vecchio e si riscarica da solo
  static const staleAfter = Duration(minutes: 15);

  /// prima apertura dell'app: si parte con Roma, così la Home non è vuota
  static const _defaultCity = City(
    id: 3169070,
    name: 'Roma',
    latitude: 41.89193,
    longitude: 12.51133,
    region: 'Lazio',
    country: 'Italia',
  );

  List<City> _cities = [];
  City? _selected;
  final Map<int, CityWeather> _weather = {};
  bool _fahrenheit = false;
  AppLifecycleListener? _lifecycle;

  List<City> get cities => List.unmodifiable(_cities);
  City? get selected => _selected;
  bool get fahrenheit => _fahrenheit;

  WindUnit _wind = WindUnit.kmh;
  PressureUnit _pressure = PressureUnit.hPa;
  RainUnit _rain = RainUnit.mm;

  /// tutte le unità scelte nelle Opzioni
  Units get units => Units(
    fahrenheit: _fahrenheit,
    wind: _wind,
    pressure: _pressure,
    rain: _rain,
  );

  CityWeather weatherOf(City city) => _weather[city.id] ?? const CityWeather();

  /// Carica preferiti, impostazioni e cache dal disco, poi aggiorna tutto
  /// dalla rete senza aspettare: l'app si apre subito con i dati salvati.
  void init() {
    _cities = _storage.loadCities() ?? [_defaultCity];
    final selectedId = _storage.loadSelectedId();
    _selected =
        _cities.where((c) => c.id == selectedId).firstOrNull ??
        _cities.firstOrNull;
    _fahrenheit = _storage.getBool('fahrenheit');
    // salvate col nome dell'enum; un nome sconosciuto torna al metrico
    T load<T extends Enum>(List<T> values, String key, T fallback) =>
        values.asNameMap()[_storage.getString(key)] ?? fallback;
    _wind = load(WindUnit.values, 'wind', WindUnit.kmh);
    _pressure = load(PressureUnit.values, 'pressure', PressureUnit.hPa);
    _rain = load(RainUnit.values, 'rain', RainUnit.mm);

    for (final city in _cities) {
      final cached = _storage.loadWeather(city.id);
      if (cached == null) continue;
      try {
        _weather[city.id] = CityWeather(
          weather: Weather.fromJson(cached.$1, fetchedAt: cached.$2),
        );
      } catch (_) {
        // formato cambiato tra una versione e l'altra: si ignora
      }
    }

    // quando si torna nell'app dopo un po' i dati si aggiornano da soli
    _lifecycle = AppLifecycleListener(onResume: refreshStale);
    refreshAll();
  }

  // ---- meteo ----

  /// Scarica il meteo di [city]. Se fallisce si tiene quello vecchio e si
  /// segna l'errore, che la Home mostra in un banner.
  ///
  /// Se per quella città un download è già in corso non ne parte un altro:
  /// si restituisce lo stesso Future, così chi aspetta (per esempio il
  /// trascinamento per aggiornare) finisce quando arrivano davvero i dati.
  Future<void> refresh(City city) => _inFlight[city.id] ??= _download(city)
      // graffe, non freccia: remove() restituisce il Future stesso e
      // whenComplete lo aspetterebbe all'infinito
      .whenComplete(() {
        _inFlight.remove(city.id);
      });

  final Map<int, Future<void>> _inFlight = {};

  Future<void> _download(City city) async {
    final old = weatherOf(city);
    _weather[city.id] = old.copyWith(loading: true, error: old.error);
    notifyListeners();

    try {
      final json = await _api.forecast(city);
      final now = DateTime.now();
      final weather = Weather.fromJson(json, fetchedAt: now);
      _weather[city.id] = CityWeather(weather: weather);
      await _storage.saveWeather(city.id, json, now);
    } on WeatherApiException catch (e) {
      _weather[city.id] = old.copyWith(loading: false, error: e.message);
    } catch (_) {
      _weather[city.id] = old.copyWith(
        loading: false,
        error: 'Dati meteo non leggibili',
      );
    }
    // la città potrebbe essere stata tolta nel frattempo
    if (!_cities.contains(city)) _weather.remove(city.id);
    notifyListeners();
  }

  Future<void> refreshAll() => Future.wait(_cities.map(refresh));

  /// Aggiorna solo le città con dati più vecchi di [staleAfter] (o senza dati).
  Future<void> refreshStale() => Future.wait(
    _cities
        .where((c) {
          final w = weatherOf(c).weather;
          return w == null ||
              DateTime.now().difference(w.fetchedAt) > staleAfter;
        })
        .map(refresh),
  );

  // ---- città ----

  void select(City city) {
    _selected = city;
    _storage.saveSelectedId(city.id);
    notifyListeners();
    final w = weatherOf(city).weather;
    if (w == null || DateTime.now().difference(w.fetchedAt) > staleAfter) {
      refresh(city);
    }
  }

  bool contains(City city) => _cities.contains(city);

  /// Aggiunge [city] ai preferiti (se non c'è già) e la seleziona.
  void add(City city) {
    if (!_cities.contains(city)) {
      _cities = [..._cities, city];
      _storage.saveCities(_cities);
    }
    select(city);
  }

  /// Toglie [city]. Se era quella selezionata si passa alla prima rimasta.
  void remove(City city) {
    _cities = _cities.where((c) => c != city).toList();
    _weather.remove(city.id);
    _storage.saveCities(_cities);
    _storage.removeWeather(city.id);
    if (_selected == city) {
      _selected = _cities.firstOrNull;
      _storage.saveSelectedId(_selected?.id);
    }
    notifyListeners();
  }

  /// Rimette una città tolta per sbaglio (il tasto "Annulla").
  void restore(City city, int index) {
    if (_cities.contains(city)) return;
    _cities = [..._cities]..insert(index.clamp(0, _cities.length), city);
    _storage.saveCities(_cities);
    _selected ??= city;
    notifyListeners();
    refresh(city);
  }

  // ---- impostazioni ----

  set fahrenheit(bool value) {
    _fahrenheit = value;
    _storage.setBool('fahrenheit', value);
    notifyListeners();
  }

  set wind(WindUnit value) {
    _wind = value;
    _storage.setString('wind', value.name);
    notifyListeners();
  }

  set pressure(PressureUnit value) {
    _pressure = value;
    _storage.setString('pressure', value.name);
    notifyListeners();
  }

  set rain(RainUnit value) {
    _rain = value;
    _storage.setString('rain', value.name);
    notifyListeners();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    super.dispose();
  }
}

/// Mette il [WeatherController] a disposizione di tutto l'albero dei widget.
/// Chi chiama `WeatherScope.of(context)` viene ridisegnato a ogni modifica.
class WeatherScope extends InheritedNotifier<WeatherController> {
  const WeatherScope({
    super.key,
    required WeatherController controller,
    required super.child,
  }) : super(notifier: controller);

  static WeatherController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WeatherScope>()!.notifier!;
}
