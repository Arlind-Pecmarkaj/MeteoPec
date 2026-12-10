// Telefono in orizzontale: ogni pagina si apre senza testo che esce dai
// pannelli (un overflow farebbe fallire il test) e la barra in basso mette
// l'icona accanto al nome.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meteo_pec/main.dart';
import 'package:meteo_pec/pages/home_page.dart';
import 'package:meteo_pec/services/storage.dart';
import 'package:meteo_pec/services/weather_api.dart';
import 'package:meteo_pec/state/weather_controller.dart';
import 'package:meteo_pec/theme/theme_controller.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final forecast = File('test/fixtures/forecast.json').readAsStringSync();
  final air = File('test/fixtures/air.json').readAsStringSync();
  final client = MockClient(
    (req) async => http.Response(
      req.url.host.startsWith('air-quality') ? air : forecast,
      200,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ),
  );

  testWidgets('in orizzontale tutte le pagine stanno nello schermo', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 360);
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

    // Home: manifesto a sinistra, il resto a destra
    expect(find.text('Roma'), findsOneWidget);
    expect(find.text('OGGI'), findsOneWidget);

    // barra in basso: icona e nome sulla stessa riga
    final icon = tester.getCenter(find.byIcon(Icons.home_rounded));
    final label = tester.getCenter(find.text('Home'));
    expect((icon.dy - label.dy).abs(), lessThan(4));
    expect(label.dx, greaterThan(icon.dx));

    // dettaglio del giorno in due colonne: i giorni sono più in basso
    // nella colonna che scorre
    await tester.scrollUntilVisible(
      find.textContaining('GIORNI'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(HomePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final day = find.byIcon(Icons.chevron_right_rounded).first;
    await tester.ensureVisible(day);
    await tester.pumpAndSettle();
    await tester.tap(day);
    await tester.pumpAndSettle();
    expect(find.text('ORA PER ORA'), findsOneWidget);
    await tester.tap(find.byTooltip('Indietro'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Città'));
    await tester.pumpAndSettle();
    expect(find.text('Le tue città'), findsOneWidget);

    await tester.tap(find.text('Opzioni'));
    await tester.pumpAndSettle();
    expect(find.text('UNITÀ DI MISURA'), findsOneWidget);
  });
}
