/// Unità di misura scelte nelle Opzioni. I dati restano sempre in km/h,
/// hPa e mm, come arrivano da Open-Meteo: si convertono solo per mostrarli,
/// come per i °F. Così le soglie delle frasi ("vento forte", "pressione
/// alta") non cambiano con l'unità.
library;

enum WindUnit {
  kmh('km/h'),
  ms('m/s'),
  mph('mph'),
  knots('nodi');

  const WindUnit(this.label);
  final String label;

  double fromKmh(double v) => switch (this) {
    kmh => v,
    ms => v / 3.6,
    mph => v / 1.609344,
    knots => v / 1.852,
  };

  /// "12 km/h", "3,4 m/s": i m/s sono numeri piccoli, serve un decimale
  String format(double kmh) {
    final v = fromKmh(kmh);
    return this == ms ? '${decimal(v, 1)} $label' : '${v.round()} $label';
  }
}

enum PressureUnit {
  hPa('hPa'),
  mmHg('mmHg'),
  inHg('inHg');

  const PressureUnit(this.label);
  final String label;

  double fromHpa(num hPa) => switch (this) {
    PressureUnit.hPa => hPa.toDouble(),
    mmHg => hPa * 0.750062,
    inHg => hPa * 0.0295300,
  };

  /// "1013 hPa", "760 mmHg", "29,92 inHg"
  String format(num hPa) {
    final v = fromHpa(hPa);
    return this == inHg ? '${decimal(v, 2)} $label' : '${v.round()} $label';
  }
}

enum RainUnit {
  mm('mm'),
  inch('in');

  const RainUnit(this.label);
  final String label;

  double fromMm(double mm) => this == inch ? mm / 25.4 : mm;

  /// "3,4 mm", "0,13 in"
  String format(double mm) =>
      '${decimal(fromMm(mm), this == inch ? 2 : 1)} $label';

  /// Quantità approssimata per le frasi: "circa 3 mm", "meno di 1 mm".
  /// In pollici la soglia è 0,1 in (circa 2,5 mm).
  String about(double mm) {
    if (this == RainUnit.mm) {
      return mm < 1 ? 'meno di 1 mm' : 'circa ${mm.round()} mm';
    }
    final v = fromMm(mm);
    return v < 0.1 ? 'meno di 0,1 in' : 'circa ${decimal(v, 1)} in';
  }
}

/// Numero con [digits] decimali e la virgola, come si scrive in italiano.
/// Gli zeri in fondo restano: "29,90" si legge come una misura precisa.
String decimal(double v, int digits) =>
    v.toStringAsFixed(digits).replaceAll('.', ',');

/// Tutte le unità insieme, da passare alle pagine.
class Units {
  const Units({
    this.fahrenheit = false,
    this.wind = WindUnit.kmh,
    this.pressure = PressureUnit.hPa,
    this.rain = RainUnit.mm,
  });

  final bool fahrenheit;
  final WindUnit wind;
  final PressureUnit pressure;
  final RainUnit rain;
}
