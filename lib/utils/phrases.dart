// Frasi in italiano che raccontano il meteo al posto di numeri e griglie.
// Le soglie sono in °C e km/h, come i dati: si convertono solo i numeri
// mostrati (formatTemp).

import '../models/units.dart';
import '../models/weather.dart';
import 'format.dart';

/// Cosa mettersi, dalla temperatura percepita adesso.
String outfitFor(double feelsLike) {
  if (feelsLike <= 0) return 'Fa freddo vero: cappotto, sciarpa e guanti.';
  if (feelsLike <= 7) return 'Serve il cappotto.';
  if (feelsLike <= 13) return 'Esci con la giacca.';
  if (feelsLike <= 19) return 'Basta una felpa o una giacca leggera.';
  if (feelsLike <= 25) return 'Si sta bene a maniche corte.';
  return 'Fa caldo: vestiti leggeri e acqua con te.';
}

/// Come va la temperatura nelle prossime 12 ore: sale, scende o resta lì.
/// [hours] parte dall'ora in corso. [current] è la temperatura di adesso
/// (quella grande in Home): se manca si usa quella dell'ora in corso, che
/// può differire di un grado e la frase contraddirebbe il numero grande.
String trendFor(
  List<HourlyWeather> hours, {
  required bool fahrenheit,
  double? current,
}) {
  if (hours.isEmpty) return '';
  String t(double c) => formatTemp(c, fahrenheit: fahrenheit);
  final now = current ?? hours.first.temperature;
  final next = hours.skip(1).take(12).toList();
  if (next.isEmpty) return 'Adesso ${t(now)}.';
  final warm = next.reduce((a, b) => b.temperature > a.temperature ? b : a);
  final cold = next.reduce((a, b) => b.temperature < a.temperature ? b : a);
  if (warm.temperature - now >= 2) {
    return 'Adesso ${t(now)}, verso le ${warm.time.hour} '
        'si arriva a ${t(warm.temperature)}.';
  }
  if (now - cold.temperature >= 2) {
    return 'Adesso ${t(now)}, verso le ${cold.time.hour} '
        'si scende a ${t(cold.temperature)}.';
  }
  return 'Temperatura stabile, intorno a ${t(now)}.';
}

/// Serve l'ombrello? Dalla probabilità di pioggia più alta della giornata.
String umbrellaFor(int rainChance) {
  if (rainChance >= 60) return 'Porta l\'ombrello.';
  if (rainChance >= 30) return 'Un ombrello in borsa non guasta.';
  return 'Niente pioggia in vista.';
}

/// Le tre frasi insieme: il riassunto della giornata in Home.
String todaySentence(Weather w, {required bool fahrenheit}) => [
  outfitFor(w.current.feelsLike),
  trendFor(w.hourly, fahrenheit: fahrenheit, current: w.current.temperature),
  umbrellaFor(w.today.rainChance),
].where((s) => s.isNotEmpty).join(' ');

/// Riassunto di un giorno della settimana, per il dettaglio.
String daySentence(DailyWeather d, {RainUnit rainUnit = RainUnit.mm}) {
  final rain = d.rainMm;
  if (d.rainChance >= 30) {
    final mm = switch (rain) {
      null || < 0.1 => '',
      _ => ', ${rainUnit.about(rain)} in tutto',
    };
    final what = d.code.isSnow ? 'Neve' : 'Pioggia';
    final likely = d.rainChance >= 60 ? 'probabile' : 'possibile';
    return '$what $likely (${d.rainChance}%)$mm.';
  }
  return 'Giornata asciutta.';
}

// dettagli: una parola che dice se il numero è tanto o poco

String feelsPhrase(double feelsLike, double temperature) {
  final diff = feelsLike - temperature;
  if (diff <= -1.5) return 'sembra più freddo';
  if (diff >= 1.5) return 'sembra più caldo';
  return 'come quella reale';
}

String humidityPhrase(int humidity) {
  if (humidity < 30) return 'aria secca';
  if (humidity <= 70) return 'nella norma';
  return 'aria umida';
}

/// Scala di Beaufort semplificata.
String windPhrase(double kmh) {
  if (kmh < 6) return 'calmo';
  if (kmh < 20) return 'brezza leggera';
  if (kmh < 39) return 'vento moderato';
  if (kmh < 62) return 'vento forte';
  return 'burrasca';
}

String pressurePhrase(int hPa) {
  if (hPa < 1005) return 'bassa';
  if (hPa > 1020) return 'alta';
  return 'nella media';
}

/// Scala dell'OMS per l'indice UV.
String uvPhrase(double uv) {
  final u = uv.round();
  if (u <= 2) return 'basso';
  if (u <= 5) return 'moderato';
  if (u <= 7) return 'alto';
  if (u <= 10) return 'molto alto';
  return 'estremo';
}

/// "9 h 15 min di luce"
String daylightPhrase(DateTime sunrise, DateTime sunset) {
  final d = sunset.difference(sunrise);
  final m = d.inMinutes % 60;
  return '${d.inHours} h${m == 0 ? '' : ' $m min'} di luce';
}
