import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_style.dart';
import 'glass_rim.dart';

/// Matrice colore che regola la saturazione: 1 non cambia niente,
/// sopra 1 i colori dietro al vetro diventano più vivi.
List<double> saturationMatrix(double s) {
  const r = 0.213, g = 0.715, b = 0.072;
  return [
    (1 - s) * r + s, (1 - s) * g, (1 - s) * b, 0, 0, //
    (1 - s) * r, (1 - s) * g + s, (1 - s) * b, 0, 0,
    (1 - s) * r, (1 - s) * g, (1 - s) * b + s, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

/// Filtro del vetro: sfocatura leggera e colori più saturi, così quello
/// che c'è dietro resta riconoscibile invece di diventare una nebbia.
ImageFilter glassFilter({required double blur, required double saturation}) {
  return ImageFilter.compose(
    outer: ColorFilter.matrix(saturationMatrix(saturation)),
    inner: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
  );
}

/// Pannello di vetro. Raggio e sfocatura, se non indicati, vengono dal tema.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding,
    this.radius,
    this.blur,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? radius;
  final double? blur;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final r = radius ?? style.dims.panelRadius;
    final shape = BorderRadius.circular(r);
    return CustomPaint(
      foregroundPainter: GlassRimPainter(
        radius: r,
        color: style.palette.rimLight,
        width: style.dims.rimWidth,
      ),
      child: ClipRRect(
        borderRadius: shape,
        child: BackdropFilter(
          filter: glassFilter(
            blur: blur ?? style.dims.panelBlur,
            saturation: style.dims.glassSaturation,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [style.palette.glassStart, style.palette.glassEnd],
              ),
            ),
            child: Padding(
              padding: padding ?? EdgeInsets.all(style.dims.panelPadding),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
