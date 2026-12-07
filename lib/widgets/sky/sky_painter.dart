import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/sky_scene.dart';
import 'sky_colors.dart';

/// Disegna il cielo: gradiente, sole o luna, stelle, nuvole, nebbia,
/// pioggia, neve e lampi.
///
/// Niente stato che cambia da un frame all'altro: la posizione di ogni goccia,
/// fiocco o nuvola è una funzione del tempo [time] (in secondi) e del suo
/// numero. Così il pittore si può ridisegnare in qualsiasi istante, anche
/// fermo (t = 0) quando le animazioni sono spente.
///
/// Durante il cambio di scena disegna la vecchia ([previous]) che svanisce
/// e la nuova che compare, con [mix] da 0 a 1.
class SkyPainter extends CustomPainter {
  SkyPainter({
    required this.scene,
    required this.colors,
    required this.time,
    required this.sunColor,
    this.brightness = Brightness.light,
    this.previous,
    this.previousColors,
    this.mix,
  }) : super(repaint: Listenable.merge([time, mix]));

  final SkyScene scene;
  final SkyColors colors;
  final SkyScene? previous;
  final SkyColors? previousColors;

  /// avanzamento del cambio di scena, null se non c'è un cambio in corso
  final Animation<double>? mix;

  /// secondi dall'inizio dell'animazione
  final ValueNotifier<double> time;

  /// colore del sole, dal tema
  final Color sunColor;

  /// nel tema scuro nuvole, nebbia e alone del sole sono più tenui: il
  /// bianco pieno su un cielo scurito sembrerebbe acceso
  final Brightness brightness;

  double get _soft => brightness == Brightness.dark ? 0.5 : 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    final m = (previous == null || mix == null) ? 1.0 : mix!.value;
    final t = time.value;

    // gradiente di fondo, sfumato tra la vecchia e la nuova scena
    final c = previousColors == null || m >= 1
        ? colors
        : SkyColors.lerp(previousColors!, colors, m);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter, [
          c.top,
          c.bottom,
        ]),
    );

    if (previous != null && m < 1) _scene(canvas, size, previous!, t, 1 - m);
    _scene(canvas, size, scene, t, m);
  }

  /// Tutti gli elementi di una scena, con opacità complessiva [o].
  void _scene(Canvas canvas, Size size, SkyScene s, double t, double o) {
    final night = s.phase == DayPhase.night;
    final cond = s.condition;

    // quanto si vedono sole, luna e stelle attraverso le nuvole
    final clearness = switch (cond) {
      SkyCondition.clear => 1.0,
      SkyCondition.partlyCloudy => 0.8,
      SkyCondition.cloudy => 0.3,
      SkyCondition.fog => 0.35,
      SkyCondition.rain || SkyCondition.snow => 0.15,
      SkyCondition.storm => 0.0,
    };

    if (night) {
      _stars(canvas, size, t, o * (clearness - 0.2).clamp(0, 1));
      // col temporale la luna sparisce del tutto: un disco grigio
      // sbiadito in mezzo alla pioggia sembrava una macchia
      if (clearness > 0) _moon(canvas, size, o * clearness);
    } else {
      if (clearness > 0) _sun(canvas, size, s, o * clearness);
    }

    final clouds = switch (cond) {
      SkyCondition.partlyCloudy => (2 + 4 * s.intensity).round(),
      SkyCondition.cloudy ||
      SkyCondition.rain ||
      SkyCondition.snow ||
      SkyCondition.storm => 7,
      _ => 0,
    };
    if (clouds > 0) _clouds(canvas, size, s, t, clouds, o);
    if (cond == SkyCondition.fog) _fog(canvas, size, t, night, o);
    if (cond == SkyCondition.rain || cond == SkyCondition.storm) {
      _rain(canvas, size, t, cond == SkyCondition.storm ? 1 : s.intensity, o);
    }
    if (cond == SkyCondition.snow) _snow(canvas, size, t, s.intensity, o);
    if (cond == SkyCondition.storm) _lightning(canvas, size, t, o);
  }

  // ---- sole e luna ----

  void _sun(Canvas canvas, Size size, SkyScene s, double o) {
    if (o <= 0) return;
    final p = s.sunProgress;
    // arco: basso ai lati (alba, tramonto), alto a mezzogiorno
    final center = Offset(
      size.width * (0.12 + 0.76 * p),
      size.height * (0.30 - 0.22 * math.sin(math.pi * p)),
    );
    final golden = s.phase == DayPhase.golden;
    // alone chiaro sotto: l'arancio che sfuma nell'azzurro diventerebbe
    // grigio-verde, sul chiaro invece sfuma in pesca
    _glow(canvas, center, size.width * 0.62, Colors.white, 0.45 * o * _soft);
    _glow(
      canvas,
      center,
      size.width * (golden ? 0.34 : 0.26),
      golden ? const Color(0xFFFFB066) : sunColor,
      sunColor.a * o,
    );
  }

  void _moon(Canvas canvas, Size size, double o) {
    if (o <= 0) return;
    // sotto la barra di ricerca, non dietro: il vetro la deformerebbe
    final center = Offset(size.width * 0.78, size.height * 0.2);
    final r = size.width * 0.055;
    _glow(canvas, center, r * 6, const Color(0xFFBFD4FF), 0.25 * o);
    canvas.drawCircle(
      center,
      r,
      Paint()..color = const Color(0xFFF4F1E6).withValues(alpha: 0.95 * o),
    );
  }

  // ---- stelle ----

  void _stars(Canvas canvas, Size size, double t, double o) {
    if (o <= 0) return;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < 80; i++) {
      final x = _rnd(i, 1) * size.width;
      final y = _rnd(i, 2) * size.height * 0.7;
      // ognuna brilla con il suo ritmo
      final twinkle = 0.55 + 0.45 * math.sin(t * (0.8 + 2 * _rnd(i, 3)) + i);
      paint
        ..strokeWidth = 1 + 1.6 * _rnd(i, 4)
        ..color = Colors.white.withValues(alpha: 0.85 * twinkle * o);
      canvas.drawPoints(ui.PointMode.points, [Offset(x, y)], paint);
    }
  }

  // ---- nuvole ----

  void _clouds(
    Canvas canvas,
    Size size,
    SkyScene s,
    double t,
    int count,
    double o,
  ) {
    final night = s.phase == DayPhase.night;
    final heavy =
        s.condition != SkyCondition.partlyCloudy &&
        s.condition != SkyCondition.clear;
    final color = night
        ? const Color(0xFF8A9BB5)
        : heavy
        // grigio-azzurro: le nuvole quasi bianche schiarivano troppo il
        // centro dello schermo e il testo bianco non si leggeva
        ? const Color(0xFFB3C1D0)
        : Colors.white;
    final alpha = (night ? 0.22 : (heavy ? 0.42 : 0.6) * _soft) * o;
    final w = size.width;

    for (var i = 0; i < count; i++) {
      final cw = w * (0.55 + 0.5 * _rnd(i, 10)); // larghezza della nuvola
      final speed = 5 + 9 * _rnd(i, 11); // px al secondo
      final span = w + cw * 2;
      final x = (_rnd(i, 12) * span + t * speed) % span - cw;
      final y = size.height * (0.04 + 0.5 * _rnd(i, 13));
      // una nuvola = qualche cerchio sfumato sovrapposto
      for (var k = 0; k < 4; k++) {
        final cx = x + cw * (0.2 + 0.6 * k / 3);
        final cy = y + cw * 0.06 * math.sin(k * 2.1 + i);
        final r = cw * (0.22 + 0.12 * _rnd(i * 4 + k, 14));
        _glow(canvas, Offset(cx, cy), r, color, alpha);
      }
    }
  }

  // ---- nebbia ----

  void _fog(Canvas canvas, Size size, double t, bool night, double o) {
    final color = night ? const Color(0xFF9AA6B5) : Colors.white;
    for (var i = 0; i < 6; i++) {
      // fasce alte e molto sovrapposte, così non si vedono le righe
      final bandH = size.height * 0.4;
      final y =
          size.height * (-0.05 + 0.17 * i) +
          math.sin(t * 0.15 + i * 1.7) * size.height * 0.03;
      final rect = Rect.fromLTWH(-20, y, size.width + 40, bandH);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(
            rect.topCenter,
            rect.bottomCenter,
            [
              color.withValues(alpha: 0),
              color.withValues(alpha: (night ? 0.1 : 0.18 * _soft) * o),
              color.withValues(alpha: 0),
            ],
            const [0, 0.5, 1],
          ),
      );
    }
  }

  // ---- pioggia ----

  void _rain(Canvas canvas, Size size, double t, double intensity, double o) {
    final n = (50 + 170 * intensity).round();
    final points = <Offset>[];
    final h = size.height;
    for (var i = 0; i < n; i++) {
      final len = 14 + 16 * _rnd(i, 20);
      final speed = 650 + 450 * _rnd(i, 21);
      final span = h + len;
      final y = (_rnd(i, 22) * span + t * speed) % span - len;
      // il vento le inclina un po' e le sposta mentre cadono
      final x = (_rnd(i, 23) * size.width + y * 0.18) % size.width;
      points
        ..add(Offset(x, y))
        ..add(Offset(x + len * 0.18, y + len));
    }
    canvas.drawPoints(
      ui.PointMode.lines,
      points,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.32 * o)
        ..strokeWidth = 1.3
        ..strokeCap = StrokeCap.round,
    );
  }

  // ---- neve ----

  void _snow(Canvas canvas, Size size, double t, double intensity, double o) {
    final n = (40 + 110 * intensity).round();
    final paint = Paint()..strokeCap = StrokeCap.round;
    final h = size.height;
    for (var i = 0; i < n; i++) {
      final r = 1.5 + 2.5 * _rnd(i, 30);
      final speed = 30 + 50 * _rnd(i, 31);
      final span = h + 10;
      final y = (_rnd(i, 32) * span + t * speed) % span - 5;
      // oscilla a destra e sinistra mentre scende
      final x =
          _rnd(i, 33) * size.width + math.sin(t * (0.6 + _rnd(i, 34)) + i) * 18;
      paint
        ..strokeWidth = r * 2
        ..color = Colors.white.withValues(alpha: (0.5 + 0.4 * _rnd(i, 35)) * o);
      canvas.drawPoints(ui.PointMode.points, [Offset(x, y)], paint);
    }
  }

  // ---- lampi ----

  /// Un lampo ogni 13 secondi circa, debole (al massimo 18% di bianco) e
  /// breve. Le linee guida WCAG (2.3.1) chiedono meno di 3 lampi al secondo:
  /// qui si è molto sotto. Con le animazioni spente il tempo è fermo a 0 e
  /// il lampo non c'è.
  void _lightning(Canvas canvas, Size size, double t, double o) {
    if (t == 0) return;
    const cycle = 6.5;
    final n = (t / cycle).floor();
    if (_rnd(n, 40) < 0.5) return; // un ciclo su due, a caso
    final f = t / cycle - n;
    // doppio bagliore: due picchi ravvicinati
    final flash = f < 0.03
        ? f / 0.03
        : f < 0.05
        ? 1 - (f - 0.03) / 0.02
        : f < 0.07
        ? 0.6
        : f < 0.1
        ? 0.6 * (1 - (f - 0.07) / 0.03)
        : 0.0;
    if (flash <= 0) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = Colors.white.withValues(alpha: 0.18 * flash * o),
    );
  }

  // ---- utilità ----

  /// cerchio sfumato dal centro (opaco) al bordo (trasparente)
  void _glow(Canvas canvas, Offset c, double r, Color color, double alpha) {
    if (alpha <= 0) return;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = ui.Gradient.radial(c, r, [
          color.withValues(alpha: alpha),
          color.withValues(alpha: 0),
        ]),
    );
  }

  /// Numero "casuale" tra 0 e 1, sempre uguale per la stessa coppia
  /// (i, k): ogni goccia ha le sue caratteristiche fisse.
  static double _rnd(int i, int k) {
    final v = math.sin(i * 12.9898 + k * 78.233) * 43758.5453;
    return v - v.floorToDouble();
  }

  @override
  bool shouldRepaint(SkyPainter old) =>
      old.scene != scene ||
      old.colors != colors ||
      old.previous != previous ||
      old.sunColor != sunColor ||
      old.brightness != brightness;
}
