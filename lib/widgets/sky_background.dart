import 'dart:async';

import 'package:flutter/material.dart';

import '../models/sky_scene.dart';
import '../theme/app_style.dart';
import 'sky/sky_colors.dart';
import 'sky/sky_painter.dart';
import 'sky/sky_scope.dart';

/// Sfondo del cielo che cambia con il meteo e l'ora della città selezionata
/// (vedi [SkyScope] e [SkyPainter]). Serve anche a dare qualcosa di colorato
/// da sfocare ai pannelli di vetro, altrimenti non si vedrebbero.
///
/// Prestazioni: tutto quello che si muove qui sotto costringe il vetro e le
/// sfocature sopra a ricalcolarsi. Per questo:
/// - l'animazione va a 30 frame al secondo con un Timer, non a ogni vsync
///   (sul telefono di prova sarebbero 120 al secondo);
/// - si ferma quando la scena è immobile (sereno di giorno), in modalità
///   telefono lento, se il sistema chiede meno animazioni (accessibilità) e
///   quando l'app va in background;
/// - il pittore sta in un RepaintBoundary, così si ridisegna solo il cielo.
class SkyBackground extends StatefulWidget {
  const SkyBackground({super.key});

  @override
  State<SkyBackground> createState() => _SkyBackgroundState();
}

class _SkyBackgroundState extends State<SkyBackground>
    with SingleTickerProviderStateMixin {
  static const _frame = Duration(milliseconds: 33); // ~30 fps

  final _time = ValueNotifier<double>(0);
  final _clock = Stopwatch();
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;
  bool _resumed = true;

  // cambio di scena: la vecchia svanisce mentre compare la nuova
  late final AnimationController _mix = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  SkyScene? _scene;
  SkyColors? _colors;
  SkyScene? _previous;
  SkyColors? _previousColors;

  bool _shouldAnimate = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _resumed = true;
        _syncTimer();
      },
      onPause: () {
        _resumed = false;
        _syncTimer();
      },
    );
    _mix.addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        setState(() {
          _previous = null;
          _previousColors = null;
        });
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scene = SkyScope.sceneOf(context);
    final colors =
        SkyScope.colorsOf(context) ??
        SkyColors.of(scene, AppStyle.of(context).brightness);
    final style = AppStyle.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    if (_scene != null && (scene != _scene || colors != _colors)) {
      // sfuma dalla scena attuale alla nuova, se le animazioni sono permesse
      if (!reduceMotion) {
        _previous = _scene;
        _previousColors = _colors;
        _mix.forward(from: 0);
      }
    }
    _scene = scene;
    _colors = colors;
    _shouldAnimate = scene.animated && !style.simple && !reduceMotion;
    _syncTimer();
  }

  /// Avvia o ferma il timer dell'animazione secondo le condizioni attuali.
  void _syncTimer() {
    final run = _shouldAnimate && _resumed;
    if (run && _timer == null) {
      _clock.start();
      _timer = Timer.periodic(_frame, (_) {
        _time.value = _clock.elapsedMilliseconds / 1000;
      });
    } else if (!run && _timer != null) {
      _timer!.cancel();
      _timer = null;
      _clock.stop();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    _mix.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: SkyPainter(
          scene: _scene!,
          colors: _colors!,
          previous: _previous,
          previousColors: _previousColors,
          mix: _previous == null ? null : _mix,
          time: _time,
          sunColor: AppStyle.of(context).palette.sun,
          brightness: AppStyle.of(context).brightness,
        ),
      ),
    );
  }
}
