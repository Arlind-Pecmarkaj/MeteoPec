import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../theme/app_style.dart';
import '../utils/format.dart';

/// Linea della temperatura ora per ora, disegnata direttamente sul cielo
/// (senza pannello). Sta tutta nella larghezza dello schermo: niente
/// scorrimento orizzontale, che litigherebbe con lo scorrimento tra le
/// pagine. Ogni [every] ore: icona, eventuale pioggia, temperatura e ora.
class TempLine extends StatelessWidget {
  const TempLine({
    super.key,
    required this.hours,
    required this.fahrenheit,
    this.every = 3,
    this.firstLabel,
  });

  final List<HourlyWeather> hours;
  final bool fahrenheit;
  final int every;

  /// testo al posto dell'ora per il primo punto ("Ora")
  final String? firstLabel;

  static const height = 168.0;

  @override
  Widget build(BuildContext context) {
    final style = context.style;
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _TempLinePainter(
          hours: hours,
          fahrenheit: fahrenheit,
          every: every,
          firstLabel: firstLabel,
          line: style.palette.text,
          accent: style.palette.accent,
          shadows: style.palette.textShadows,
          hourStyle: text.labelMedium!,
          tempStyle: text.titleMedium!,
          rainStyle: text.labelMedium!.copyWith(fontSize: 11),
        ),
      ),
    );
  }
}

class _TempLinePainter extends CustomPainter {
  _TempLinePainter({
    required this.hours,
    required this.fahrenheit,
    required this.every,
    required this.firstLabel,
    required this.line,
    required this.accent,
    required this.shadows,
    required this.hourStyle,
    required this.tempStyle,
    required this.rainStyle,
  });

  final List<HourlyWeather> hours;
  final bool fahrenheit;
  final int every;
  final String? firstLabel;
  final Color line;
  final Color accent;
  final List<Shadow> shadows;
  final TextStyle hourStyle;
  final TextStyle tempStyle;
  final TextStyle rainStyle;

  // fasce verticali, dall'alto: icona, pioggia, curva con le temperature
  // sopra i punti, ore in basso
  static const _iconY = 14.0;
  static const _rainY = 38.0;
  static const _curveTop = 78.0;
  static const _curveBottom = 128.0;
  static const _hourY = 156.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (hours.length < 2) return;
    // margine ai lati: le etichette dei punti agli estremi restano dentro
    const side = 18.0;
    final n = hours.length;
    final dx = (size.width - 2 * side) / (n - 1);
    final temps = hours.map((h) => h.temperature).toList();
    final lo = temps.reduce(math.min);
    final hi = temps.reduce(math.max);
    final span = math.max(hi - lo, 3.0); // con 1° di differenza resta piatta
    final mid = (hi + lo) / 2;
    Offset at(int i) {
      final y = 0.5 - (temps[i] - mid) / span;
      return Offset(side + dx * i, _curveTop + (_curveBottom - _curveTop) * y);
    }

    // curva morbida (Catmull-Rom): le maniglie di ogni punto seguono la
    // direzione tra il punto prima e quello dopo. Con le maniglie piatte
    // ogni ora diventava un piccolo scalino.
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < n; i++) {
      final p0 = at(math.max(i - 2, 0)), p1 = at(i - 1);
      final p2 = at(i), p3 = at(math.min(i + 1, n - 1));
      final c1 = p1 + (p2 - p0) / 6;
      final c2 = p2 - (p3 - p1) / 6;
      path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
    }

    // velo sotto la curva, che svanisce verso il basso
    final fill = Path.from(path)
      ..lineTo(at(n - 1).dx, _hourY - 18)
      ..lineTo(at(0).dx, _hourY - 18)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [line.withValues(alpha: 0.22), line.withValues(alpha: 0)],
        ).createShader(Rect.fromLTRB(0, _curveTop, size.width, _hourY - 18)),
    );

    // ombra sotto la linea, come per il testo, poi la linea
    if (shadows.isNotEmpty) {
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = shadows.first.color.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..color = line.withValues(alpha: 0.9),
    );

    for (var i = 0; i < n; i += every) {
      final p = at(i);
      final h = hours[i];
      canvas.drawCircle(p, 4, Paint()..color = line);

      _text(
        canvas,
        formatTemp(h.temperature, fahrenheit: fahrenheit),
        tempStyle,
        Offset(p.dx, p.dy - 14),
      );
      _text(
        canvas,
        i == 0 && firstLabel != null ? firstLabel! : twoDigits(h.time.hour),
        hourStyle,
        Offset(p.dx, _hourY),
      );
      final icon = h.code.icon(isDay: h.isDay);
      _text(
        canvas,
        String.fromCharCode(icon.codePoint),
        TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 24,
          color: h.code.isSunny && h.isDay ? accent : line,
          shadows: shadows,
        ),
        Offset(p.dx, _iconY),
      );
      if (h.rainChance >= 20) {
        _text(canvas, '${h.rainChance}%', rainStyle, Offset(p.dx, _rainY));
      }
    }
  }

  /// testo centrato in [center]
  void _text(Canvas canvas, String s, TextStyle style, Offset center) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(_TempLinePainter old) =>
      old.hours != hours ||
      old.fahrenheit != fahrenheit ||
      old.line != line ||
      old.firstLabel != firstLabel;
}
