import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';
import 'package:provider/provider.dart';

import 'app_shell.dart';
import 'services/location.dart';
import 'services/place_api.dart';
import 'services/rain_alert.dart';
import 'services/storage.dart';
import 'services/weather_api.dart';
import 'state/weather_controller.dart';
import 'theme/dark/dark_theme.dart';
import 'theme/light/light_theme.dart';
import 'theme/theme_controller.dart';
import 'widgets/edge_blur.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // carica in anticipo gli shader del vetro
  await LiquidGlass.precache();
  // e quello della sfocatura sotto le barre
  await EdgeBlur.load();

  final storage = await Storage.open();

  // avviso pioggia: WorkManager deve sapere a ogni avvio quale funzione
  // eseguire in background; se era acceso si ripianifica (non costa niente
  // e lo rimette a posto dopo un aggiornamento dell'app). Nel browser non
  // c'è: niente lavoro in background né notifiche locali.
  const alerts = kIsWeb ? null : RainAlertScheduler();
  if (alerts != null) {
    try {
      await alerts.init();
      if (storage.getBool(RainAlert.enabledKey)) await alerts.schedule();
    } catch (e) {
      debugPrint('Avviso pioggia non disponibile: $e');
    }
  }

  // i due controller arrivano a tutte le pagine con provider, che li
  // ridisegna quando cambiano e li chiude con l'app
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => WeatherController(
            api: WeatherApi(),
            storage: storage,
            location: const LocationService(),
            places: PlaceApi(),
            alerts: alerts,
          )..init(),
        ),
        ChangeNotifierProvider(create: (_) => ThemeController.load(storage)),
      ],
      child: const MeteoPecApp(),
    ),
  );
}

class MeteoPecApp extends StatelessWidget {
  const MeteoPecApp({super.key});

  @override
  Widget build(BuildContext context) {
    // icone bianche nella barra di stato, lo sfondo è sempre abbastanza scuro
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    );

    final theme = context.watch<ThemeController>();
    final base = theme.dark ? darkStyle : lightStyle;
    return MaterialApp(
      title: 'MeteoPec',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(simple: theme.slow).themeData(),
      home: const AppShell(),
    );
  }
}
