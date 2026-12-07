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
    required this.rimWidth,
    required this.edgeBlur,
    required this.edgeBlurLength,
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

  // bordo della lente del selettore
  final double rimWidth;

  // sfocatura del contenuto che scorre sotto le barre: forza di ogni fascia
  // e lunghezza della zona sfocata oltre il bordo della barra
  final double edgeBlur;
  final double edgeBlurLength;

  // testi
  final double tempSize;
  final double titleSize;
  final double headingSize;
  final double bodySize;
  final double labelSize;
}
