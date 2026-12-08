import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import '../models/city.dart';
import '../models/weather.dart';
import 'storage.dart';
import 'weather_api.dart';

/// Avviso pioggia: ogni 15 minuti circa, anche ad app chiusa, Android fa
/// partire [rainAlertWorker], che scarica il meteo della posizione (o della
/// città della Home) e manda una notifica se sta per piovere.
///
/// Il lavoro in background lo pianifica WorkManager di Android (pacchetto
/// workmanager): 15 minuti è il minimo che concede, e col telefono a
/// riposo può anche aspettare di più.
class RainAlert {
  RainAlert({
    required this.storage,
    required this.api,
    required this.notify,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final Storage storage;
  final WeatherApi api;

  /// mostra la notifica (titolo, testo); nei test è finta
  final Future<void> Function(String title, String body) notify;
  final DateTime Function() _clock;

  /// chiave delle Opzioni
  static const enabledKey = 'rain_alert';

  /// quando è partito l'ultimo avviso: per non ripeterlo a ogni controllo
  static const _lastKey = 'rain_alert_last';

  /// dopo un avviso si sta zitti per un po', anche se la pioggia "si sposta"
  /// di qualche minuto da un controllo all'altro
  static const quiet = Duration(hours: 2);

  /// si avvisa solo se la pioggia comincia entro un'ora: "tra 100 min" non
  /// serve, se ne riparla al prossimo controllo
  static const ahead = Duration(minutes: 60);

  /// Il testo dell'avviso, o null se non c'è niente da dire: se non piove
  /// nelle prossime 2 ore, se piove già (lo si vede dalla finestra) o se
  /// comincia tra più di [ahead]. [now] è l'ora della città.
  static String? message(Weather w, {DateTime? now}) {
    final steps = w.nowcast.steps;
    final first = steps.indexWhere((s) => s.wet);
    if (first <= 0) return null;
    now ??= w.cityNow() ?? w.current.time;
    if (steps[first].time.difference(now) > ahead) return null;
    return w.nowcast.summary(now);
  }

  /// La città da controllare: la posizione GPS se c'è, se no quella aperta
  /// nella Home, se no la prima dei preferiti.
  City? place() {
    final here = storage.loadHere();
    if (here != null) return here;
    final cities = storage.loadCities() ?? const [];
    final id = storage.loadSelectedId();
    return cities.where((c) => c.id == id).firstOrNull ?? cities.firstOrNull;
  }

  /// Un controllo. Restituisce il testo mandato, o null.
  Future<String?> check() async {
    if (!storage.getBool(enabledKey)) return null;
    final city = place();
    if (city == null) return null;

    final last = DateTime.tryParse(storage.getString(_lastKey) ?? '');
    final now = _clock();
    if (last != null && now.difference(last) < quiet) return null;

    final json = await api.forecast(city);
    final w = Weather.fromJson(json, fetchedAt: now);
    final text = message(w, now: w.cityNow(now));
    if (text == null) return null;

    await notify(city.name, text);
    await storage.setString(_lastKey, now.toIso8601String());
    return text;
  }
}

// ---- notifiche ----

final _plugin = FlutterLocalNotificationsPlugin();
var _ready = false;

Future<void> _initNotifications() async {
  if (_ready) return;
  await _plugin.initialize(
    settings: const InitializationSettings(
      // icona bianca in res/drawable: Android usa solo la sagoma
      android: AndroidInitializationSettings('ic_notification'),
    ),
  );
  _ready = true;
}

Future<void> _show(String title, String body) async {
  await _initNotifications();
  await _plugin.show(
    id: 1,
    title: title,
    body: body,
    notificationDetails: const NotificationDetails(
      android: AndroidNotificationDetails(
        'rain',
        'Avviso pioggia',
        channelDescription: 'Pioggia in arrivo nella prossima ora',
        importance: Importance.high,
        priority: Priority.high,
      ),
    ),
  );
}

// ---- lavoro in background ----

const _task = 'rain-alert';

/// Punto d'ingresso del lavoro in background: Android lo chiama in un
/// isolate a parte, senza l'app aperta. Il pragma impedisce al compilatore
/// di toglierlo, visto che dal codice Dart non lo chiama nessuno.
@pragma('vm:entry-point')
void rainAlertWorker() {
  Workmanager().executeTask((task, _) async {
    try {
      // i plugin (salvataggio, notifiche) in questo isolate vanno registrati
      DartPluginRegistrant.ensureInitialized();
      // l'app può aver cambiato posizione o Opzioni nel frattempo: si
      // rileggono dal disco invece di fidarsi di una copia vecchia
      await (await SharedPreferences.getInstance()).reload();
      final storage = await Storage.open();
      await RainAlert(
        storage: storage,
        api: WeatherApi(),
        notify: _show,
      ).check();
    } catch (e) {
      debugPrint('Avviso pioggia: $e');
    }
    // true anche se è fallito: si riprova comunque al prossimo giro
    return true;
  });
}

/// Accende e spegne il controllo periodico. Separato dal resto così i test
/// usano una versione finta, senza Android.
class RainAlertScheduler {
  const RainAlertScheduler();

  /// da chiamare all'avvio: dice a WorkManager quale funzione eseguire
  Future<void> init() => Workmanager().initialize(rainAlertWorker);

  /// Chiede il permesso per le notifiche (da Android 13) e pianifica il
  /// controllo. false se il permesso è stato negato.
  Future<bool> enable() async {
    await _initNotifications();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission() ?? true;
    if (!granted) return false;
    await schedule();
    return true;
  }

  /// Pianifica il controllo ogni 15 minuti, solo con la rete. Se c'è già
  /// lo aggiorna senza ricominciare il conto.
  Future<void> schedule() => Workmanager().registerPeriodicTask(
    _task,
    _task,
    frequency: const Duration(minutes: 15),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );

  Future<void> disable() => Workmanager().cancelByUniqueName(_task);
}
