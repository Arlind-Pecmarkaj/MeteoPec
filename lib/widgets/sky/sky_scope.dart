import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../../models/sky_scene.dart';
import '../../state/weather_controller.dart';
import '../../theme/app_style.dart';
import 'sky_colors.dart';

/// Solo in debug: forza una scena per provare tutti i cieli senza aspettare
/// che piova davvero. Si sceglie nelle Opzioni.
final debugSkyOverride = ValueNotifier<SkyScene?>(null);

/// Calcola la scena del cielo per la città selezionata e la mette a
/// disposizione di chi sta sotto: lo sfondo la disegna, le barre della
/// modalità lenta ne prendono il colore.
///
/// Ricalcola quando cambia il meteo (WeatherController), quando cambia il tema e
/// una volta al minuto, perché l'ora che passa può portare il tramonto.
class SkyScope extends StatefulWidget {
  const SkyScope({super.key, required this.child});

  final Widget child;

  static SkyScene sceneOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SkyData>()?.scene ??
      SkyScene.fallback;

  /// null fuori da uno SkyScope (per esempio in un test di un singolo widget)
  static SkyColors? colorsOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SkyData>()?.colors;

  @override
  State<SkyScope> createState() => _SkyScopeState();
}

class _SkyScopeState extends State<SkyScope> {
  Timer? _minute;

  @override
  void initState() {
    super.initState();
    _minute = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    debugSkyOverride.addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    _minute?.cancel();
    debugSkyOverride.removeListener(_rebuild);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WeatherController>();
    final city = controller.selected;
    final weather = city == null ? null : controller.weatherOf(city).weather;
    final scene =
        debugSkyOverride.value ??
        (weather == null
            ? SkyScene.fallback
            : SkyScene.from(weather, weather.cityNow()));
    final colors = SkyColors.of(scene, AppStyle.of(context).brightness);
    return _SkyData(scene: scene, colors: colors, child: widget.child);
  }
}

class _SkyData extends InheritedWidget {
  const _SkyData({
    required this.scene,
    required this.colors,
    required super.child,
  });

  final SkyScene scene;
  final SkyColors colors;

  @override
  bool updateShouldNotify(_SkyData old) =>
      old.scene != scene || old.colors != colors;
}
