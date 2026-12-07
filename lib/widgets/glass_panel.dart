import 'package:flutter/material.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

import '../theme/app_style.dart';
import 'sky/sky_scope.dart';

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
    // in modalità lenta le barre sono quasi opache: prendono il colore del
    // cielo attuale, così di notte non restano azzurre
    final sky = SkyScope.colorsOf(context)?.middle ?? p.skyBottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bar
              ? [
                  Color.alphaBlend(p.plainStart, sky.withValues(alpha: 0.97)),
                  Color.alphaBlend(p.plainEnd, sky.withValues(alpha: 0.97)),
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
    // Il vetro segue quello che ha dietro, come su iOS: sopra un cielo scuro
    // (notte, temporale) il vetro chiaro diventerebbe un grigio latte e il
    // testo bianco non si leggerebbe, quindi si usa quello scuro anche nel
    // tema chiaro.
    final sky = SkyScope.colorsOf(context)?.middle;
    final darkSky = sky != null && sky.computeLuminance() < darkSkyLuminance;
    final glass = darkSky ? Brightness.dark : style.brightness;
    return LiquidGlassLayer(
      settings: LiquidGlassSettings.ios27Regular(brightness: glass),
      defaultAppearance: glass == Brightness.light
          ? _lightAppearance
          : LiquidGlassAppearance.ios27Regular(brightness: glass),
      child: child,
    );
  }

  /// Vetro chiaro di iOS 27 con meno saturazione. Il preset originale
  /// aumenta del 17% il colore di ciò che sta dietro (chromaGain 1.169):
  /// sopra il cielo azzurro il vetro diventava ciano. Con 0.8 resta un
  /// azzurro più bianco, come una lastra smerigliata.
  /// Il package espone questi parametri solo tramite fromJson.
  /// sotto questa luminanza (0 nero, 1 bianco) il cielo conta come scuro
  static const darkSkyLuminance = 0.12;

  /// Il velo blu notte (tint) scurisce appena il vetro: sui cieli chiari
  /// (neve, nebbia) il testo bianco dentro i pannelli resta leggibile.
  static final _lightAppearance = LiquidGlassAppearance(
    tint: const Color(0x2E0A2A4A),
    // API sperimentale: se il package la cambia, si torna al preset
    // ignore: experimental_member_use
    colorModel: LiquidGlassColorModel.fromJson({
      'preset': 'ios27Light',
      'chromaGain': [0.8, 0.6],
    }),
  );
}
