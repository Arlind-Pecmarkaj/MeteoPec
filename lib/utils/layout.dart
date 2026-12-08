import 'package:flutter/widgets.dart';

/// Come si dispongono le pagine a seconda dello schermo.
///
/// - telefono in verticale: una colonna, come sempre
/// - tablet in verticale: una colonna centrata, larga al massimo
///   [maxColumnWidth], così le righe non diventano lunghissime
/// - in orizzontale (telefono o tablet): due colonne affiancate
class Layout {
  const Layout._(this.size);

  factory Layout.of(BuildContext context) =>
      Layout._(MediaQuery.sizeOf(context));

  final Size size;

  /// larghezza massima di una colonna sola
  static const maxColumnWidth = 600.0;

  /// spazio tra le due colonne
  static const columnGap = 20.0;

  /// in orizzontale e abbastanza largo per due colonne
  bool get wide => size.width > size.height && size.width >= 600;

  /// Margini laterali per centrare una colonna sola larga al massimo
  /// [maxColumnWidth]: si aggiungono a quelli della pagina.
  EdgeInsets center(EdgeInsets padding) {
    final room = size.width - padding.horizontal;
    final extra = room > maxColumnWidth ? (room - maxColumnWidth) / 2 : 0.0;
    return padding.copyWith(
      left: padding.left + extra,
      right: padding.right + extra,
    );
  }
}

/// Due colonne affiancate in una pagina che scorre: [start] e [end] sono le
/// liste di widget delle due colonne, allineate in alto.
class TwoColumns extends StatelessWidget {
  const TwoColumns({
    super.key,
    required this.start,
    required this.end,
    this.startFlex = 1,
    this.endFlex = 1,
  });

  final List<Widget> start;
  final List<Widget> end;
  final int startFlex;
  final int endFlex;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: startFlex,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: start,
        ),
      ),
      const SizedBox(width: Layout.columnGap),
      Expanded(
        flex: endFlex,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: end,
        ),
      ),
    ],
  );
}
