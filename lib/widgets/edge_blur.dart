import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

/// Sfocatura progressiva lungo un bordo: più ci si avvicina al bordo più
/// il contenuto che ci scorre sotto è sfocato.
///
/// Si ottiene sovrapponendo parecchie fasce sempre più corte. Ogni fascia
/// aggiunge un po' di sfocatura, e la sfocatura di fasce sovrapposte si
/// somma quadraticamente (due da sigma 3 fanno circa 4,2). Con il sigma di
/// ogni fascia scelto come sotto, la sfocatura totale cresce in modo lineare
/// da 0 a [maxSigma], e il primo gradino è abbastanza piccolo da non vedersi.
///
/// [axis] è la direzione del bordo: verticale per le barre in alto e in
/// basso, orizzontale per le liste a scorrimento laterale. [size] è l'altezza
/// (o la larghezza) della zona sfocata.
class EdgeBlur extends StatelessWidget {
  const EdgeBlur({
    super.key,
    required this.size,
    required this.maxSigma,
    this.axis = Axis.vertical,
    this.fromStart = true,
    this.steps = 10,
  });

  final double size;
  final double maxSigma;
  final Axis axis;

  /// true: la zona parte da sopra (o da sinistra); false: da sotto (o da destra)
  final bool fromStart;
  final int steps;

  @override
  Widget build(BuildContext context) {
    final vertical = axis == Axis.vertical;
    final unit = maxSigma / steps;
    return IgnorePointer(
      child: SizedBox(
        width: vertical ? null : size,
        height: vertical ? size : null,
        child: Stack(
          children: [
            for (var i = 0; i < steps; i++)
              // somma dei quadrati dei sigma da 0 a i = (unit * (i + 1))²
              _band(
                vertical,
                size * (steps - i) / steps,
                unit * math.sqrt(2 * i + 1),
              ),
          ],
        ),
      ),
    );
  }

  Widget _band(bool vertical, double length, double sigma) {
    final band = ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: const SizedBox.expand(),
      ),
    );
    if (vertical) {
      return Positioned(
        top: fromStart ? 0 : null,
        bottom: fromStart ? null : 0,
        left: 0,
        right: 0,
        height: length,
        child: band,
      );
    }
    return Positioned(
      left: fromStart ? 0 : null,
      right: fromStart ? null : 0,
      top: 0,
      bottom: 0,
      width: length,
      child: band,
    );
  }
}
