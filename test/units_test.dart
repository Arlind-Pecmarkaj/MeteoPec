// Conversioni delle unità di misura: i dati arrivano in km/h, hPa e mm.

import 'package:flutter_test/flutter_test.dart';
import 'package:meteo_pec/models/units.dart';

void main() {
  test('vento', () {
    expect(WindUnit.kmh.format(36), '36 km/h');
    expect(WindUnit.ms.format(36), '10,0 m/s');
    expect(WindUnit.mph.format(16.09344), '10 mph');
    expect(WindUnit.knots.format(18.52), '10 nodi');
  });

  test('pressione', () {
    expect(PressureUnit.hPa.format(1013), '1013 hPa');
    expect(PressureUnit.mmHg.format(1013), '760 mmHg');
    expect(PressureUnit.inHg.format(1013), '29,91 inHg');
  });

  test('pioggia', () {
    expect(RainUnit.mm.format(3.44), '3,4 mm');
    expect(RainUnit.inch.format(25.4), '1,00 in');
    expect(RainUnit.mm.about(0.5), 'meno di 1 mm');
    expect(RainUnit.mm.about(3.4), 'circa 3 mm');
    expect(RainUnit.inch.about(1), 'meno di 0,1 in');
    expect(RainUnit.inch.about(12.7), 'circa 0,5 in');
    expect(RainUnit.inch.about(3.4), 'circa 0,1 in');
  });
}
