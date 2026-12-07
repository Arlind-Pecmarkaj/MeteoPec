import 'package:flutter/material.dart';

import '../theme/app_style.dart';

/// Sfondo del cielo. Serve a dare qualcosa di colorato da sfocare
/// ai pannelli di vetro, altrimenti non si vedrebbero.
class SkyBackground extends StatelessWidget {
  const SkyBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final p = AppStyle.of(context).palette;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [p.skyTop, p.skyBottom],
            ),
          ),
        ),
        // il sole, in alto a destra
        _Blob(alignment: const Alignment(1.0, -0.92), size: 280, color: p.sun),
        // un paio di nuvole
        _Blob(
          alignment: const Alignment(-1.1, -0.1),
          size: 280,
          color: p.cloud,
        ),
        _Blob(alignment: const Alignment(1.2, 0.35), size: 340, color: p.cloud),
        _Blob(alignment: const Alignment(-0.6, 0.95), size: 300, color: p.glow),
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.alignment,
    required this.size,
    required this.color,
  });

  final Alignment alignment;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
