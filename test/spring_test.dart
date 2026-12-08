// Le molle: arrivano dove devono, in un tempo ragionevole, e la pillola
// della barra rimbalza appena mentre la pagina no.

import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meteo_pec/utils/spring.dart';

void main() {
  test('la curva a molla va da 0 a 1', () {
    final c = SpringCurve(Springs.page);
    expect(c.transform(0), 0);
    expect(c.transform(1), 1);
    expect(c.transform(0.5), inInclusiveRange(0.5, 1));
  });

  test(
    'il cambio di pagina non supera la pagina e dura meno di un secondo',
    () {
      final c = SpringCurve(Springs.page);
      for (var t = 0.0; t <= 1; t += 0.01) {
        expect(c.transform(t), lessThanOrEqualTo(1.0001));
      }
      expect(c.settle, lessThan(const Duration(seconds: 1)));
      expect(c.settle, greaterThan(const Duration(milliseconds: 250)));
    },
  );

  test('la pillola supera l\'arrivo di poco e torna indietro', () {
    final sim = SpringSimulation(Springs.selector, 0, 1, 0);
    var peak = 0.0;
    for (var t = 0.0; t < 2; t += 1 / 120) {
      if (sim.x(t) > peak) peak = sim.x(t);
    }
    // un rimbalzo che si vede ma non disturba: tra il 2 e il 10%
    expect(peak, inInclusiveRange(1.02, 1.1));
  });
}
