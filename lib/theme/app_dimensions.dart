/// Misure di un tema: spazi, raggi, sfocature e dimensioni dei testi.
class AppDimensions {
  const AppDimensions({
    required this.screenPadding,
    required this.gap,
    required this.panelPadding,
    required this.panelRadius,
    required this.tileRadius,
    required this.searchHeight,
    required this.searchRadius,
    required this.searchTop,
    required this.navHeight,
    required this.navRadius,
    required this.navPillRadius,
    required this.navBottom,
    required this.panelBlur,
    required this.barBlur,
    required this.glassSaturation,
    required this.rimWidth,
    required this.edgeBlur,
    required this.tempSize,
    required this.titleSize,
    required this.headingSize,
    required this.bodySize,
    required this.labelSize,
  });

  // spazi
  final double screenPadding;
  final double gap;
  final double panelPadding;

  // raggi
  final double panelRadius;
  final double tileRadius;

  // barra di ricerca
  final double searchHeight;
  final double searchRadius;
  final double searchTop;

  // barra in basso
  final double navHeight;
  final double navRadius;
  final double navPillRadius;
  final double navBottom;

  // vetro
  final double panelBlur;
  final double barBlur;
  final double glassSaturation; // 1 = colori invariati
  final double rimWidth;

  // sfocatura sotto le barre quando il contenuto ci scorre dietro
  final double edgeBlur;

  // testi
  final double tempSize;
  final double titleSize;
  final double headingSize;
  final double bodySize;
  final double labelSize;
}
