import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../models/air_quality.dart';
import '../models/city.dart';
import '../models/units.dart';
import '../models/weather.dart';
import '../services/location.dart';
import '../services/place_api.dart';
import '../services/rain_alert.dart';
import '../services/storage.dart';
import '../services/weather_api.dart';

/// Stato del meteo di una città: i dati (anche vecchi, dalla cache), se è in
/// corso un aggiornamento e l'eventuale errore dell'ultimo tentativo.
class CityWeather {
  const CityWeather({this.weather, this.air, this.loading = false, this.error});

  final Weather? weather;

  /// qualità dell'aria: può mancare anche quando il meteo c'è (è un
  /// servizio diverso, che può non rispondere)
  final AirQuality? air;
  final bool loading;
  final String? error;

  CityWeather copyWith({
    Weather? weather,
    AirQuality? air,
    bool? loading,
    String? error,
  }) => CityWeather(
    weather: weather ?? this.weather,
    air: air ?? this.air,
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
  /// [location] e [places] servono alla posizione GPS nella Home. Se
  /// mancano (nei test) la posizione semplicemente non c'è.
  WeatherController({
    required this._api,
    required this._storage,
    this.location,
    this.places,
    this.alerts,
  });

  final WeatherApi _api;
  final Storage _storage;
  WeatherApi get api => _api;
  final LocationService? location;
  final PlaceApi? places;

  /// accende e spegne l'avviso pioggia in background; null nei test
  final RainAlertScheduler? alerts;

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

  /// La "città" che segue il GPS (id [City.hereId]), null se la posizione
  /// non si è mai potuta avere. Non sta tra i preferiti: non si toglie e
  /// si aggiorna da sola.
  City? _here;
  City? get here => _here;

  /// true mentre si cerca la posizione
  bool _locating = false;
  bool get locating => _locating;

  /// la posizione e i preferiti: tutto quello di cui si scarica il meteo
  List<City> get _all => [?_here, ..._cities];
  bool get fahrenheit => _fahrenheit;

  bool _rainAlert = false;

  /// avviso pioggia acceso (si spegne da solo se il permesso è negato)
  bool get rainAlert => _rainAlert;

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
    final saved = _storage.loadCities();
    // prima apertura: si chiede subito la posizione, e se c'è la Home
    // parte da lì invece che da Roma
    final firstLaunch = saved == null;
    _cities = saved ?? [_defaultCity];
    if (firstLaunch) _storage.saveCities(_cities);
    _here = location == null ? null : _storage.loadHere();
    // la prima volta che la posizione arriva (anche aggiornando da una
    // versione senza GPS) la Home passa lì; dopo decide l'utente
    _showHereOnce = _here == null;
    final selectedId = _storage.loadSelectedId();
    _selected =
        _all.where((c) => c.id == selectedId).firstOrNull ??
        _cities.firstOrNull ??
        _here;
    _fahrenheit = _storage.getBool('fahrenheit');
    _rainAlert = _storage.getBool(RainAlert.enabledKey);
    // salvate col nome dell'enum; un nome sconosciuto torna al metrico
    T load<T extends Enum>(List<T> values, String key, T fallback) =>
        values.asNameMap()[_storage.getString(key)] ?? fallback;
    _wind = load(WindUnit.values, 'wind', WindUnit.kmh);
    _pressure = load(PressureUnit.values, 'pressure', PressureUnit.hPa);
    _rain = load(RainUnit.values, 'rain', RainUnit.mm);

    for (final city in _all) {
      final cached = _storage.loadWeather(city.id);
      if (cached == null) continue;
      try {
        final air = _storage.loadAir(city.id);
        _weather[city.id] = CityWeather(
          weather: Weather.fromJson(cached.$1, fetchedAt: cached.$2),
          air: air == null ? null : AirQuality.fromJson(air),
        );
      } catch (_) {
        // formato cambiato tra una versione e l'altra: si ignora
      }
    }

    // quando si torna nell'app dopo un po' i dati si aggiornano da soli,
    // e anche la posizione (senza chiedere il permesso)
    _lifecycle = AppLifecycleListener(
      onResume: () {
        refreshStale();
        updateHere();
      },
    );
    refreshAll();
    if (firstLaunch) {
      useHere();
    } else {
      updateHere();
    }
  }

  // ---- posizione ----

  /// Sotto questa distanza la posizione è "la stessa": non si richiede il
  /// nome del luogo e non si riscarica il meteo apposta.
  static const _samePlaceKm = 2.0;

  /// vedi init(): true finché la posizione non è mai arrivata
  bool _showHereOnce = false;

  /// Aggiorna la posizione se il permesso c'è già. Non chiede niente: si
  /// usa all'avvio e al ritorno nell'app.
  Future<void> updateHere() async {
    final loc = location;
    if (loc == null || _locating) return;
    final pos = await loc.currentIfAllowed();
    if (pos != null) await _setHere(pos.latitude, pos.longitude);
  }

  /// "Usa la tua posizione": chiede il permesso se serve, poi mostra la
  /// posizione nella Home. Restituisce il messaggio d'errore, o null.
  Future<String?> useHere() async {
    final loc = location;
    if (loc == null) return 'Posizione non disponibile';
    if (_locating) return null;
    _locating = true;
    notifyListeners();
    try {
      final pos = await loc.current();
      await _setHere(pos.latitude, pos.longitude);
      if (_here case final here?) select(here);
      return null;
    } on LocationException catch (e) {
      return e.message;
    } catch (_) {
      return 'Posizione non disponibile';
    } finally {
      _locating = false;
      notifyListeners();
    }
  }

  Future<void> _setHere(double lat, double lon) async {
    final old = _here;
    if (old != null &&
        _km(old.latitude, old.longitude, lat, lon) < _samePlaceKm) {
      // stesso posto: basta il meteo, se è vecchio
      final w = weatherOf(old).weather;
      if (w == null || DateTime.now().difference(w.fetchedAt) > staleAfter) {
        refresh(old);
      }
      return;
    }
    final place = await places?.lookup(lat, lon);
    final here = City(
      id: City.hereId,
      name: place?.name ?? 'La tua posizione',
      latitude: lat,
      longitude: lon,
      region: place?.region,
      country: place?.country,
    );
    _here = here;
    if (_selected?.isHere ?? false) _selected = here;
    _storage.saveHere(here);
    if (_showHereOnce) {
      _showHereOnce = false;
      _selected = here;
      _storage.saveSelectedId(here.id);
    }
    notifyListeners();
    // posto nuovo: il meteo salvato è di un altro luogo
    refresh(here);
  }

  /// Distanza approssimata in km: per distanze piccole basta l'equirettangolare.
  static double _km(double lat1, double lon1, double lat2, double lon2) {
    const r = 6371.0;
    final x =
        (lon2 - lon1) *
        math.pi /
        180 *
        math.cos((lat1 + lat2) / 2 * math.pi / 180);
    final y = (lat2 - lat1) * math.pi / 180;
    return r * math.sqrt(x * x + y * y);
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

    // l'aria si chiede insieme al meteo, non dopo: si aspetta una volta sola
    final air = _downloadAir(city);
    try {
      final json = await _api.forecast(city);
      final now = DateTime.now();
      final weather = Weather.fromJson(json, fetchedAt: now);
      _weather[city.id] = CityWeather(
        weather: weather,
        air: await air ?? old.air,
      );
      await _storage.saveWeather(city.id, json, now);
    } on WeatherApiException catch (e) {
      _weather[city.id] = old.copyWith(loading: false, error: e.message);
    } catch (_) {
      _weather[city.id] = old.copyWith(
        loading: false,
        error: 'Dati meteo non leggibili',
      );
    }
    // la città potrebbe essere stata tolta nel frattempo (la posizione no:
    // non sta tra i preferiti ma resta)
    if (!_all.contains(city)) _weather.remove(city.id);
    notifyListeners();
  }

  /// La qualità dell'aria, o null se il servizio non risponde: allora si
  /// tiene quella di prima, e il meteo si mostra lo stesso.
  Future<AirQuality?> _downloadAir(City city) async {
    try {
      final json = await _api.airQuality(city);
      final air = AirQuality.fromJson(json);
      await _storage.saveAir(city.id, json);
      return air;
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshAll() => Future.wait(_all.map(refresh));

  /// Aggiorna solo le città con dati più vecchi di [staleAfter] (o senza dati).
  Future<void> refreshStale() => Future.wait(
    _all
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
      _selected = _cities.firstOrNull ?? _here;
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

  /// Accende o spegne l'avviso pioggia. Accendendolo si chiede il permesso
  /// per le notifiche: se è negato resta spento e si restituisce false.
  Future<bool> setRainAlert(bool on) async {
    final a = alerts;
    if (a != null) {
      try {
        if (on) {
          if (!await a.enable()) return false;
        } else {
          await a.disable();
        }
      } catch (e) {
        debugPrint('Avviso pioggia: $e');
        return false;
      }
    }
    _rainAlert = on;
    _storage.setBool(RainAlert.enabledKey, on);
    notifyListeners();
    return true;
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
