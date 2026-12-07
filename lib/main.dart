import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import 'app_shell.dart';
import 'theme/dark/dark_theme.dart';
import 'theme/light/light_theme.dart';
import 'theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // carica in anticipo gli shader del vetro
  await LiquidGlass.precache();
  runApp(const MeteoPecApp());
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

    return ListenableBuilder(
      listenable: Listenable.merge([darkMode, slowPhone]),
      builder: (context, _) {
        final base = darkMode.value ? darkStyle : lightStyle;
        return MaterialApp(
          title: 'MeteoPec',
          debugShowCheckedModeBanner: false,
          theme: base.copyWith(simple: slowPhone.value).themeData(),
          home: const AppShell(),
        );
      },
    );
  }
}
