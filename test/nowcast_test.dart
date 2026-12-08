// Frasi della pioggia nelle prossime 2 ore e del confronto con ieri.

import 'package:flutter_test/flutter_test.dart';
import 'package:meteo_pec/models/nowcast.dart';

void main() {
  final start = DateTime(2026, 12, 8, 10, 15);
  final now = DateTime(2026, 12, 8, 10, 22);

  /// 8 quarti d'ora a partire dalle 10:15 con i mm dati
  Nowcast cast(List<double> mm, {bool snow = false}) => Nowcast([
    for (var i = 0; i < mm.length; i++)
      RainStep(start.add(Duration(minutes: 15 * i)), mm[i], snow: snow),
  ]);

  test('niente pioggia: nessuna frase', () {
    expect(cast([0, 0, 0, 0, 0.05, 0, 0, 0]).summary(now), isNull);
  });

  test('pioggia in arrivo: minuti arrotondati a 5', () {
    // inizia alle 10:45, cioè tra 23 minuti
    expect(
      cast([0, 0, 0.2, 0.3, 0, 0, 0, 0]).summary(now),
      'Pioggia debole tra 25 min',
    );
  });

  test('pioggia che inizia subito dopo', () {
    expect(
      cast([0, 1.5, 1.5, 0, 0, 0, 0, 0]).summary(now),
      'Pioggia moderata tra 10 min',
    );
  });

  test('piove adesso e smette', () {
    expect(
      cast([3, 2.5, 0, 0, 0, 0, 0, 0]).summary(now),
      'Pioggia forte, smette verso le 10:45',
    );
  });

  test('piove per tutte le 2 ore', () {
    expect(
      cast(List.filled(8, 0.3), snow: true).summary(now),
      'Neve debole per almeno 2 ore',
    );
  });

  test('confronto con ieri', () {
    expect(
      compareWithYesterday(-3.6, fahrenheit: false),
      '4° più fresco di ieri',
    );
    expect(
      compareWithYesterday(2.2, fahrenheit: false),
      '2° più caldo di ieri',
    );
    expect(
      compareWithYesterday(0.3, fahrenheit: false),
      'Come ieri a quest\'ora',
    );
    expect(compareWithYesterday(5, fahrenheit: true), '9° più caldo di ieri');
  });
}
