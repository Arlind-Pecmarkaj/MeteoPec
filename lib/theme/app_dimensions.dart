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
    required this.navHeightWide,
    required this.navRadius,
    required this.navPillRadius,
    required this.navBottom,
    required this.rimWidth,
    required this.edgeBlur,
    required this.navBlur,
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
  // la stessa barra in orizzontale, con l'icona accanto al nome
  final double navHeightWide;
  final double navRadius;
  final double navPillRadius;
  final double navBottom;

  // bordo della lente del selettore
  final double rimWidth;

  // forza della sfocatura del contenuto che scorre sotto la barra in alto
  // e sotto quella in basso. La lunghezza non è un valore a parte: è piena
  // fino al bordo interno della barra e sfuma fino a zero in un margine
  // oltre, lo stesso che la barra ha dal bordo dello schermo (searchTop in
  // alto, navBottom in basso)
  final double edgeBlur;
  final double navBlur;

  // testi
  final double tempSize;
  final double titleSize;
  final double headingSize;
  final double bodySize;
  final double labelSize;
}
