import 'dart:ui';

import 'package:flutter/material.dart';

/// Sfocatura progressiva sotto una barra: più si va verso il bordo dello
/// schermo più il contenuto che scorre è sfocato. Si ottiene sovrapponendo
/// poche fasce, sempre più basse, ognuna con la sua sfocatura.
class EdgeBlur extends StatelessWidget {
  const EdgeBlur({
    super.key,
    required this.height,
    required this.fromTop,
    required this.sigma,
    this.steps = 6,
  });

  final double height;
  final bool fromTop;
  final double sigma;
  final int steps;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            for (var i = 0; i < steps; i++)
              Positioned(
                top: fromTop ? 0 : null,
                bottom: fromTop ? null : 0,
                left: 0,
                right: 0,
                height: height * (steps - i) / steps,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
