import '../utils/format.dart';

/// Precipitazione in un quarto d'ora (minutely_15 di Open-Meteo).
class RainStep {
  const RainStep(this.time, this.mm, {this.snow = false});

  /// inizio del quarto d'ora, nel fuso della città
  final DateTime time;

  /// mm caduti nel quarto d'ora
  final double mm;

  /// se in quell'ora il codice meteo è neve
  final bool snow;

  /// sotto questa soglia è solo qualche goccia: non la si conta
  bool get wet => mm >= 0.1;
}

/// Pioggia nelle prossime 2 ore, a quarti d'ora, e la frase che la
/// riassume ("Pioggia debole tra 25 min").
class Nowcast {
  const Nowcast(this.steps);

  /// gli 8 quarti d'ora a partire da quello in corso
  final List<RainStep> steps;

  static const length = 8;

  bool get anyRain => steps.any((s) => s.wet);

  /// mm del quarto d'ora più bagnato, per scalare le barre
  double get peak => steps.fold(0.0, (m, s) => s.mm > m ? s.mm : m);

  /// Frase per [now] (ora della città). null se nelle prossime 2 ore
  /// non piove: in quel caso il pannello non si mostra.
  String? summary(DateTime now) {
    if (steps.isEmpty) return null;
    final first = steps.indexWhere((s) => s.wet);
    if (first < 0) return null;

    // da dove inizia la pioggia fino a quando smette
    var end = first;
    while (end < steps.length && steps[end].wet) {
      end++;
    }
    final run = steps.sublist(first, end);
    final what = run.any((s) => s.snow) ? 'Neve' : 'Pioggia';
    final how = _intensity(run.fold(0.0, (m, s) => s.mm > m ? s.mm : m));

    if (first == 0) {
      if (end == steps.length) return '$what $how per almeno 2 ore';
      return '$what $how, smette verso le ${formatTime(steps[end].time)}';
    }
    final min = steps[first].time.difference(now).inMinutes;
    if (min <= 5) return '$what $how in arrivo';
    // a passi di 5 minuti: "tra 23 min" promette una precisione che non c'è
    final rounded = ((min + 2) ~/ 5) * 5;
    return '$what $how tra $rounded min';
  }

  /// Intensità dai mm in un quarto d'ora, portati a mm/ora (×4). Soglie
  /// come quelle dei servizi meteo: sotto 2,5 debole, sopra 7,6 forte.
  static String _intensity(double mm15) {
    final perHour = mm15 * 4;
    if (perHour < 2.5) return 'debole';
    if (perHour < 7.6) return 'moderata';
    return 'forte';
  }
}

/// "3° più fresco di ieri", "Come ieri". [diff] è oggi meno ieri in °C.
String compareWithYesterday(double diff, {required bool fahrenheit}) {
  final d = (fahrenheit ? diff * 9 / 5 : diff).round();
  if (d == 0) return 'Come ieri a quest\'ora';
  return d > 0 ? '$d° più caldo di ieri' : '${-d}° più fresco di ieri';
}
