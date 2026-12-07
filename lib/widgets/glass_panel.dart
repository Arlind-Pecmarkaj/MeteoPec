import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../theme/app_style.dart';

/// Superficie di vetro: la base di pannelli e barre.
///
/// Normalmente è un [LiquidGlass] del package (rifrazione sul bordo) e va
/// messo sotto un [PageGlass] o un [LiquidGlassLayer]. In modalità telefono
/// lento è un semplice rettangolo arrotondato semitrasparente, senza
/// sfocatura, che costa quasi niente.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.radius,
    required this.child,
    this.bar = false,
  });

  final double radius;
  final Widget child;

  /// Le barre stanno sopra i contenuti: in modalità semplice servono più
  /// opache, altrimenti il testo che scorre sotto si legge attraverso.
  final bool bar;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    if (!style.simple) {
      return LiquidGlass(
        shape: LiquidRoundedSuperellipse(borderRadius: radius),
        child: child,
      );
    }
    final p = style.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bar
              ? [
                  Color.alphaBlend(
                    p.plainStart,
                    p.skyBottom.withValues(alpha: 0.97),
                  ),
                  Color.alphaBlend(
                    p.plainEnd,
                    p.skyBottom.withValues(alpha: 0.97),
                  ),
                ]
              : [p.plainStart, p.plainEnd],
        ),
        border: Border.all(color: p.plainBorder),
      ),
      child: child,
    );
  }
}

/// Pannello delle pagine. Il raggio, se non indicato, viene dal tema.
class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.padding, this.radius});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final dims = AppStyle.of(context).dims;
    return GlassSurface(
      radius: radius ?? dims.panelRadius,
      child: Padding(
        padding: padding ?? EdgeInsets.all(dims.panelPadding),
        child: child,
      ),
    );
  }
}

/// Strato di vetro con le impostazioni del tema, uno per pagina: le pagine
/// restano tutte montate nell'IndexedStack, e con uno strato solo le forme di
/// quelle nascoste comparivano sopra la pagina visibile.
/// In modalità telefono lento non serve e non fa niente.
class PageGlass extends StatelessWidget {
  const PageGlass({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GlassLayer(child: child);
}

/// [LiquidGlassLayer] configurato dal tema, oppure niente in modalità lenta.
class GlassLayer extends StatelessWidget {
  const GlassLayer({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    if (style.simple) return child;
    return LiquidGlassLayer(
      settings: LiquidGlassSettings.ios27Regular(brightness: style.brightness),
      defaultAppearance: LiquidGlassAppearance.ios27Regular(
        brightness: style.brightness,
      ),
      child: child,
    );
  }
}
