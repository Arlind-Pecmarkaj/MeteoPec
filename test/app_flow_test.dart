// Prova i flussi dell'interfaccia senza telefono e senza rete: il client HTTP
// è finto (MockClient) e risponde con due risposte vere di Open-Meteo
// salvate in test/fixtures.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteo_pec/main.dart';
import 'package:meteo_pec/models/units.dart';
import 'package:meteo_pec/pages/home_page.dart';
import 'package:meteo_pec/pages/settings_page.dart';
import 'package:meteo_pec/services/storage.dart';
import 'package:meteo_pec/services/weather_api.dart';
import 'package:meteo_pec/state/weather_controller.dart';
import 'package:meteo_pec/theme/theme_controller.dart';
import 'package:meteo_pec/version.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final search = File('test/fixtures/search_bolo.json').readAsStringSync();
  final forecast = File('test/fixtures/forecast.json').readAsStringSync();
  final air = File('test/fixtures/air.json').readAsStringSync();

  final client = MockClient((req) async {
    final host = req.url.host;
    final body = host.startsWith('geocoding')
        ? search
        : host.startsWith('air-quality')
        ? air
        : forecast;
    return http.Response(
      body,
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  });

  testWidgets('cerca, aggiunge, apre, toglie e rimette una città', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    // telefono in verticale: anche MediaQuery deve vedere 360×800, se no
    // le pagine pensano di essere in orizzontale (la finestra dei test di
    // base è 800×600)
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final storage = await Storage.open();
    final controller = WeatherController(
      api: WeatherApi(client: client),
      storage: storage,
    );
    await tester.runAsync(() async => controller.init());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: controller),
          ChangeNotifierProvider(create: (_) => ThemeController(slow: true)),
        ],
        child: const MeteoPecApp(),
      ),
    );
    await tester.runAsync(() => controller.refreshAll());
    await tester.pumpAndSettle();

    // 1. alla prima apertura c'è Roma con le previsioni
    // (la prima schermata è il cielo: il resto è più in basso)
    expect(find.text('Roma'), findsOneWidget);
    final homeList = find
        .descendant(
          of: find.byType(HomePage),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('PROSSIME 24 ORE'),
      200,
      scrollable: homeList,
    );
    expect(find.text('OGGI'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('PROSSIMI 7 GIORNI'),
      200,
      scrollable: homeList,
    );
    // in fondo la qualità dell'aria, che arriva da un altro servizio
    await tester.scrollUntilVisible(
      find.text('ARIA'),
      200,
      scrollable: homeList,
    );
    expect(find.textContaining('Pollini'), findsOneWidget);

    // 1b. toccando un giorno si apre il dettaglio, e col tasto si torna
    final secondDay = find.byIcon(Icons.chevron_right_rounded).at(1);
    await tester.ensureVisible(secondDay);
    await tester.pumpAndSettle();
    await tester.tap(secondDay);
    await tester.pumpAndSettle();
    expect(find.text('ORA PER ORA'), findsOneWidget);
    expect(find.textContaining(' dicembre'), findsOneWidget);
    await tester.tap(find.byTooltip('Indietro'));
    await tester.pumpAndSettle();
    expect(find.text('ORA PER ORA'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Roma'),
      -300,
      scrollable: homeList,
    );

    // 2. ricerca: dopo la pausa compare Bologna nella tendina
    await tester.enterText(find.byType(TextField), 'Bolo');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.text('Bologna'), findsWidgets);

    // 3. tocco sul risultato: Bologna diventa la città della Home
    await tester.tap(find.text('Bologna').first);
    await settle(tester);
    expect(controller.selected?.name, 'Bologna');
    expect(find.text('Bologna'), findsOneWidget); // titolo della Home

    // 4. pagina Città: ci sono tutte e due
    await tester.tap(find.text('Città'));
    await tester.pumpAndSettle();
    expect(find.text('Le tue città'), findsOneWidget);
    expect(find.text('Roma'), findsOneWidget);
    expect(find.text('Bologna'), findsOneWidget);

    // 5. scorrendo a sinistra Roma sparisce...
    await tester.drag(find.text('Roma'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Roma'), findsNothing);
    expect(controller.cities.map((c) => c.name), ['Bologna']);

    // ...e con "Annulla" torna al suo posto
    await tester.tap(find.text('Annulla'));
    await settle(tester);
    expect(controller.cities.map((c) => c.name), ['Roma', 'Bologna']);

    // 6. i preferiti sono stati salvati sul "disco"
    expect(storage.loadCities()?.map((c) => c.name), ['Roma', 'Bologna']);

    // 7. °F: la temperatura cambia unità
    controller.fahrenheit = true;
    await tester.pumpAndSettle();
    expect(storage.getBool('fahrenheit'), isTrue);

    // 8. pagina Opzioni, scorrendo col dito verso sinistra dalla
    // pagina Città: si apre senza testo che esce dai pannelli (un overflow
    // farebbe fallire il test)
    await tester.drag(find.text('Le tue città'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Le tue città'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('MeteoPec $appVersion'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsPage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('MeteoPec $appVersion'), findsOneWidget);

    // 9. unità del vento: toccando "mph" si salva e i dettagli cambiano
    await tester.ensureVisible(find.text('mph'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('mph'));
    await tester.pumpAndSettle();
    expect(storage.getString('wind'), 'mph');
    expect(controller.units.wind, WindUnit.mph);

    // chiude la SnackBar e i suoi timer prima della fine del test
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}

/// Lascia finire le richieste HTTP finte: alterna un po' di tempo vero (per
/// i Future del client) e dei frame (per i Future nati nel tempo finto dei
/// test), poi aspetta che le animazioni si fermino.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}
