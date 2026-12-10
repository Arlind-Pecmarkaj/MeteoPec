// Prova la pagina Radar senza telefono e senza rete: la posizione e
// l'elenco delle immagini del radar sono finti.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:meteo_pec/pages/radar_page.dart';
import 'package:meteo_pec/services/location.dart';
import 'package:meteo_pec/services/radar_api.dart';
import 'package:meteo_pec/services/storage.dart';
import 'package:meteo_pec/services/weather_api.dart';
import 'package:meteo_pec/state/weather_controller.dart';
import 'package:meteo_pec/theme/light/light_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeLocation extends LocationService {
  _FakeLocation(this.answer);

  /// la posizione da restituire, oppure il messaggio dell'errore
  final Object answer;
  int calls = 0;

  @override
  Future<LatLng> current() async {
    calls++;
    final a = answer;
    if (a is LatLng) return a;
    throw LocationException(a as String);
  }
}

void main() {
  late int radarCalls;
  final radar = RadarApi(
    client: MockClient((req) async {
      radarCalls++;
      return http.Response(
        '{"host":"https://tilecache.rainviewer.com","radar":{"past":['
        '{"time":1796716200,"path":"/v2/radar/a"},'
        '{"time":1796716800,"path":"/v2/radar/b"},'
        '{"time":1796717400,"path":"/v2/radar/c"}]}}',
        200,
      );
    }),
  );

  Future<void> pump(WidgetTester tester, {required Widget page}) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await Storage.open();
    // niente init(): il controller non scarica il meteo, basta la città
    final controller = WeatherController(api: WeatherApi(), storage: storage);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: controller,
        child: MaterialApp(
          theme: lightStyle.copyWith(simple: true).themeData(),
          home: Scaffold(body: page),
        ),
      ),
    );
  }

  setUp(() => radarCalls = 0);

  testWidgets('finché non si apre non chiede né posizione né radar', (
    tester,
  ) async {
    final gps = _FakeLocation(const LatLng(44.49, 11.34));
    await pump(
      tester,
      page: RadarPage(
        padding: EdgeInsets.zero,
        active: false,
        location: gps,
        radar: radar,
      ),
    );
    await tester.pump();
    expect(gps.calls, 0);
    expect(radarCalls, 0);
  });

  testWidgets('aperta, mostra l\'ultima immagine del radar', (tester) async {
    final gps = _FakeLocation(const LatLng(44.49, 11.34));
    await pump(
      tester,
      page: RadarPage(
        padding: const EdgeInsets.fromLTRB(16, 100, 16, 120),
        active: true,
        location: gps,
        radar: radar,
      ),
    );
    await tester.runAsync(() => Future.delayed(Duration.zero));
    await tester.pump();
    await tester.pump();

    expect(gps.calls, 1);
    expect(radarCalls, 1);
    expect(find.textContaining('il più recente'), findsOneWidget);
    expect(find.byTooltip('Pausa'), findsOneWidget);
    expect(find.textContaining('il radar mostra'), findsNothing);

    // la pausa ferma l'animazione sull'immagine attuale
    await tester.tap(find.byTooltip('Pausa'));
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('il più recente'), findsOneWidget);
  });

  testWidgets('senza permesso il radar resta sulla città della Home', (
    tester,
  ) async {
    await pump(
      tester,
      page: RadarPage(
        padding: const EdgeInsets.fromLTRB(16, 100, 16, 120),
        active: true,
        location: _FakeLocation('Permesso di posizione negato'),
        radar: radar,
      ),
    );
    await tester.runAsync(() => Future.delayed(Duration.zero));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Permesso di posizione negato: il radar mostra Roma'),
      findsOneWidget,
    );
  });
}
