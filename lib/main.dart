import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_shell.dart';
import 'theme/dark/dark_theme.dart';
import 'theme/light/light_theme.dart';
import 'theme/theme_controller.dart';

void main() {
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

    return ValueListenableBuilder<bool>(
      valueListenable: darkMode,
      builder: (context, dark, _) => MaterialApp(
        title: 'MeteoPec',
        debugShowCheckedModeBanner: false,
        theme: (dark ? darkStyle : lightStyle).themeData(),
        home: const AppShell(),
      ),
    );
  }
}
