import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/city.dart';

/// Salvataggio sul dispositivo con shared_preferences (coppie chiave/valore,
/// su Android finiscono in un file XML privato dell'app).
///
/// Cosa si salva:
/// - la lista delle città preferite e quella selezionata
/// - l'ultima previsione e qualità dell'aria di ogni città, per l'uso
///   senza rete
/// - le impostazioni (unità di misura, tema scuro, telefono lento)
///
/// Tutti i valori sono stringhe (il JSON) o booleani/interi. Una copia sta
/// sempre anche in [_memory]: le letture sono immediate e, se il salvataggio
/// del telefono non funziona, l'app va avanti lo stesso solo in memoria.
class Storage {
  Storage._(this._prefs, this._memory);

  /// null se il salvataggio del telefono non si è aperto
  final SharedPreferences? _prefs;
  final Map<String, Object> _memory;

  /// Se il salvataggio del dispositivo non si apre (plugin nativo che
  /// manca o si rompe) l'app parte lo stesso: funziona tutto, solo che alla
  /// chiusura non resta niente. Senza questo paracadute l'errore arriverebbe
  /// prima di runApp e si vedrebbe solo l'icona dell'app, ferma.
  static Future<Storage> open() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final memory = <String, Object>{
        for (final k in prefs.getKeys())
          if (prefs.get(k) case final Object v) k: v,
      };
      return Storage._(prefs, memory);
    } catch (e) {
      debugPrint('Storage: salvataggio non disponibile, uso la memoria ($e)');
      return Storage._(null, {});
    }
  }

  /// true se i dati restano dopo la chiusura dell'app
  bool get persistent => _prefs != null;

  // ---- lettura e scrittura di base ----

  T? _get<T>(String key) {
    final v = _memory[key];
    return v is T ? v : null;
  }

  Future<void> _set(String key, Object? value) async {
    if (value == null) {
      _memory.remove(key);
    } else {
      _memory[key] = value;
    }
    final prefs = _prefs;
    if (prefs == null) return;
    try {
      await switch (value) {
        null => prefs.remove(key),
        final String s => prefs.setString(key, s),
        final int i => prefs.setInt(key, i),
        final bool b => prefs.setBool(key, b),
        _ => throw ArgumentError('tipo non salvabile: ${value.runtimeType}'),
      };
    } catch (e) {
      // un salvataggio fallito non deve far cadere l'app
      debugPrint('Storage: non ho salvato $key ($e)');
    }
  }

  static const _citiesKey = 'cities';
  static const _selectedKey = 'selected_city';
  static String _weatherKey(int cityId) => 'weather_$cityId';

  // ---- città ----

  /// null se l'app non è mai stata aperta (per distinguere dal "l'utente le
  /// ha tolte tutte")
  List<City>? loadCities() {
    final raw = _get<String>(_citiesKey);
    if (raw == null) return null;
    try {
      return (jsonDecode(raw) as List)
          .cast<Map<String, dynamic>>()
          .map(City.fromJson)
          .toList();
    } catch (_) {
      return null; // salvataggio rovinato: si riparte da capo
    }
  }

  Future<void> saveCities(List<City> cities) =>
      _set(_citiesKey, jsonEncode(cities.map((c) => c.toJson()).toList()));

  int? loadSelectedId() => _get<int>(_selectedKey);

  Future<void> saveSelectedId(int? id) => _set(_selectedKey, id);

  /// L'ultima posizione GPS trovata, con il nome del luogo. Serve anche
  /// all'avviso pioggia, che in background non chiede il GPS.
  City? loadHere() {
    final raw = _get<String>('here');
    if (raw == null) return null;
    try {
      return City.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveHere(City? city) =>
      _set('here', city == null ? null : jsonEncode(city.toJson()));

  // ---- cache del meteo ----

  /// L'ultima risposta di Open-Meteo per la città e quando era arrivata.
  (Map<String, dynamic>, DateTime)? loadWeather(int cityId) {
    final raw = _get<String>(_weatherKey(cityId));
    if (raw == null) return null;
    try {
      final saved = jsonDecode(raw) as Map<String, dynamic>;
      return (
        saved['data'] as Map<String, dynamic>,
        DateTime.parse(saved['fetchedAt'] as String),
      );
    } catch (_) {
      return null; // salvataggio vecchio o rovinato: si riscarica
    }
  }

  Future<void> saveWeather(
    int cityId,
    Map<String, dynamic> data,
    DateTime fetchedAt,
  ) => _set(
    _weatherKey(cityId),
    jsonEncode({'fetchedAt': fetchedAt.toIso8601String(), 'data': data}),
  );

  /// Toglie meteo e aria salvati della città.
  Future<void> removeWeather(int cityId) async {
    await _set(_weatherKey(cityId), null);
    await _set(_airKey(cityId), null);
  }

  // ---- cache della qualità dell'aria ----

  static String _airKey(int cityId) => 'air_$cityId';

  /// L'ultima risposta del servizio dell'aria, così com'era arrivata.
  Map<String, dynamic>? loadAir(int cityId) {
    final raw = _get<String>(_airKey(cityId));
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveAir(int cityId, Map<String, dynamic> data) =>
      _set(_airKey(cityId), jsonEncode(data));

  // ---- impostazioni ----

  bool getBool(String key) => _get<bool>(key) ?? false;
  Future<void> setBool(String key, bool value) => _set(key, value);

  String? getString(String key) => _get<String>(key);
  Future<void> setString(String key, String value) => _set(key, value);
}
