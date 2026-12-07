import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Sfocatura progressiva sotto una barra in alto o in basso: più ci si
/// avvicina alla barra più il contenuto che ci scorre sotto è sfocato.
///
/// La zona ha due parti: [solid], attaccata al bordo dello schermo e
/// sfocata al massimo (è coperta dalla barra), e il resto fino a [size],
/// dove la sfocatura cala fino a zero.
///
/// La fa uno shader (shaders/edge_blur.frag) che sfoca ogni pixel con una
/// forza diversa a seconda dell'altezza, quindi la sfumatura è continua.
/// Prima la zona era divisa in fasce con sfocature diverse, ma il passaggio
/// da una fascia all'altra si vedeva sempre come una riga sul testo; e una
/// maschera a gradiente sopra una sfocatura normale su Impeller non
/// funziona (ShaderMask cancella il BackdropFilter invece di sfumarlo).
///
/// Lo shader è una gaussiana in una direzione: ne servono due in fila,
/// orizzontale e verticale, unite con [ui.ImageFilter.compose].
///
/// Il widget va messo attaccato al bordo superiore o inferiore dello
/// schermo: lo shader lavora in coordinate dello schermo e la posizione
/// della zona si calcola dalla dimensione dello schermo.
///
/// Prestazioni: usa [BackdropFilter.grouped], quindi va messo dentro un
/// [BackdropGroup]; due EdgeBlur nello stesso gruppo condividono la stessa
/// copia dello schermo.
class EdgeBlur extends StatelessWidget {
  const EdgeBlur({
    super.key,
    required this.size,
    required this.maxSigma,
    this.solid = 0,
    this.fromTop = true,
  }) : assert(solid >= 0 && solid < size);

  final double size;
  final double maxSigma;

  /// parte vicina al bordo sfocata al massimo, senza sfumatura
  final double solid;

  /// true: zona attaccata al bordo in alto; false: al bordo in basso
  final bool fromTop;

  static ui.FragmentProgram? _program;

  /// Carica lo shader, una volta all'avvio. Se non si può (per esempio nei
  /// test, che non usano Impeller) le sfocature semplicemente non compaiono.
  static Future<void> load() async {
    if (!ui.ImageFilter.isShaderFilterSupported) return;
    try {
      _program = await ui.FragmentProgram.fromAsset('shaders/edge_blur.frag');
    } catch (_) {
      _program = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final program = _program;
    if (program == null || maxSigma <= 0) return const SizedBox.shrink();

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final height = MediaQuery.sizeOf(context).height;
    // in pixel fisici, come le coordinate dello shader
    final edge = (fromTop ? solid : height - solid) * dpr;
    final end = (fromTop ? size : height - size) * dpr;

    ui.FragmentShader pass(double dx, double dy) => program.fragmentShader()
      // 0 e 1 sono la dimensione della texture: li imposta Flutter
      ..setFloat(2, edge)
      ..setFloat(3, end)
      ..setFloat(4, maxSigma * dpr)
      ..setFloat(5, dx)
      ..setFloat(6, dy);

    final filter = ui.ImageFilter.compose(
      outer: ui.ImageFilter.shader(
        pass(0, 1),
        filterQuality: FilterQuality.low,
      ),
      inner: ui.ImageFilter.shader(
        pass(1, 0),
        filterQuality: FilterQuality.low,
      ),
    );

    return IgnorePointer(
      child: SizedBox(
        height: size,
        child: ClipRect(
          child: BackdropFilter.grouped(
            filter: filter,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
