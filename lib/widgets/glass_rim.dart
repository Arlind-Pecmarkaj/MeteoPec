import 'package:flutter/material.dart';

/// Il bordo luminoso del vetro: una linea chiara in alto a sinistra che
/// sfuma verso il centro e torna debole in basso a destra, più un
/// leggero alone all'interno. È quello che fa sembrare il pannello uno
/// spessore di vetro e non un rettangolo con il bordo.
class GlassRimPainter extends CustomPainter {
  const GlassRimPainter({
    required this.radius,
    required this.color,
    this.width = 1.4,
  });

  final double radius;
  final Color color;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final rect = bounds.deflate(width / 2);
    final rrect = RRect.fromRectAndRadius(
      rect,
      Radius.circular((radius - width / 2).clamp(0, double.infinity)),
    );

    final shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        color,
        color.withValues(alpha: color.a * 0.08),
        color.withValues(alpha: color.a * 0.08),
        color.withValues(alpha: color.a * 0.5),
      ],
      stops: const [0, 0.38, 0.62, 1],
    ).createShader(bounds);

    // alone morbido all'interno del bordo
    canvas.drawRRect(
      rrect.deflate(1.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5)
        ..shader = shader
        ..color = color.withValues(alpha: 0.35),
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = shader,
    );
  }

  @override
  bool shouldRepaint(GlassRimPainter old) =>
      old.radius != radius || old.color != color || old.width != width;
}
