import 'dart:ui';

import 'package:flutter/material.dart';

/// Sfocatura progressiva lungo un bordo: più ci si avvicina al bordo più
/// il contenuto che ci scorre sotto è sfocato.
///
/// Si ottiene sovrapponendo [steps] fasce sempre più corte, ognuna con una
/// sfocatura un po' più forte della precedente: dove si sovrappongono vince
/// la più corta, che è sopra. Così la sfocatura sale a gradini da
/// `maxSigma / steps` fino a [maxSigma] vicino al bordo.
///
/// Prestazioni: ogni BackdropFilter normale rilegge lo schermo (su Impeller
/// è una copia a schermo intero). Le fasce usano invece
/// [BackdropFilter.grouped]: leggono tutte la stessa copia, fatta una volta
/// sola dal [BackdropGroup] più vicino. Per questo EdgeBlur va messo dentro
/// un BackdropGroup; due EdgeBlur nello stesso gruppo condividono la copia.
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
    this.steps = 6,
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
            // dalla fascia più lunga e meno sfocata alla più corta e più
            // sfocata, che sta sopra a tutte
            for (var i = 0; i < steps; i++)
              _band(vertical, size * (steps - i) / steps, unit * (i + 1)),
          ],
        ),
      ),
    );
  }

  Widget _band(bool vertical, double length, double sigma) {
    final band = ClipRect(
      child: BackdropFilter.grouped(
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
