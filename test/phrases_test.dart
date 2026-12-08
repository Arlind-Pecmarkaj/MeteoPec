// Frasi della Home e del dettaglio del giorno.

import 'package:flutter_test/flutter_test.dart';
import 'package:meteo_pec/models/weather.dart';
import 'package:meteo_pec/models/weather_code.dart';
import 'package:meteo_pec/utils/format.dart';
import 'package:meteo_pec/utils/phrases.dart';

void main() {
  /// ore dalle 10 in poi con le temperature date
  List<HourlyWeather> hours(List<double> temps) => [
    for (var i = 0; i < temps.length; i++)
      HourlyWeather(
        time: DateTime(2026, 12, 8, 10 + i),
        temperature: temps[i],
        code: const WeatherCode(0),
        isDay: true,
        rainChance: 0,
      ),
  ];

  test('cosa mettersi', () {
    expect(outfitFor(-2), contains('guanti'));
    expect(outfitFor(10), 'Esci con la giacca.');
    expect(outfitFor(30), contains('caldo'));
  });

  test('la temperatura sale, scende o resta', () {
    expect(
      trendFor(hours([3, 5, 9, 11, 8]), fahrenheit: false),
      'Adesso 3°, verso le 13 si arriva a 11°.',
    );
    expect(
      trendFor(hours([9, 7, 4, 5]), fahrenheit: false),
      'Adesso 9°, verso le 12 si scende a 4°.',
    );
    expect(
      trendFor(hours([9, 9.5, 10, 8.5]), fahrenheit: false),
      'Temperatura stabile, intorno a 9°.',
    );
  });

  test('ombrello', () {
    expect(umbrellaFor(70), 'Porta l\'ombrello.');
    expect(umbrellaFor(40), contains('borsa'));
    expect(umbrellaFor(10), 'Niente pioggia in vista.');
  });

  test('riassunto di un giorno', () {
    DailyWeather day(int chance, double? mm, {int code = 61}) => DailyWeather(
      date: DateTime(2026, 12, 9),
      min: 2,
      max: 10,
      code: WeatherCode(code),
      sunrise: DateTime(2026, 12, 9, 7, 24),
      sunset: DateTime(2026, 12, 9, 16, 39),
      rainChance: chance,
      rainMm: mm,
    );
    expect(
      daySentence(day(70, 3.4)),
      'Pioggia probabile (70%), circa 3 mm in tutto.',
    );
    expect(daySentence(day(40, null, code: 73)), 'Neve possibile (40%).');
    expect(daySentence(day(10, 0)), 'Giornata asciutta.');
  });

  test('parole per i dettagli', () {
    expect(windPhrase(3), 'calmo');
    expect(windPhrase(45), 'vento forte');
    expect(uvPhrase(7), 'alto');
    expect(pressurePhrase(1032), 'alta');
    expect(
      daylightPhrase(
        DateTime(2026, 12, 9, 7, 24),
        DateTime(2026, 12, 9, 16, 39),
      ),
      '9 h 15 min di luce',
    );
  });

  test('date', () {
    expect(formatShortDate(DateTime(2026, 12, 9)), '9 dic');
    expect(formatLongDate(DateTime(2026, 12, 9)), 'Mercoledì 9 dicembre');
  });
}
