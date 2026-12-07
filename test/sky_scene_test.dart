// Prova come il meteo e l'ora diventano la scena dello sfondo.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meteo_pec/models/sky_scene.dart';
import 'package:meteo_pec/models/weather.dart';
import 'package:meteo_pec/models/weather_code.dart';

void main() {
  group('condizione dal codice WMO', () {
    SkyCondition c(int code) => SkyScene.conditionOf(WeatherCode(code)).$1;

    test('sereno, nuvole e nebbia', () {
      expect(c(0), SkyCondition.clear);
      expect(c(2), SkyCondition.partlyCloudy);
      expect(c(3), SkyCondition.cloudy);
      expect(c(45), SkyCondition.fog);
    });

    test('pioggia, neve e temporale', () {
      expect(c(61), SkyCondition.rain);
      expect(c(82), SkyCondition.rain);
      expect(c(73), SkyCondition.snow);
      expect(c(95), SkyCondition.storm);
    });

    test('la pioggia forte è più intensa della pioviggine', () {
      final drizzle = SkyScene.conditionOf(const WeatherCode(51)).$2;
      final heavy = SkyScene.conditionOf(const WeatherCode(65)).$2;
      expect(heavy, greaterThan(drizzle));
    });

    test('un codice sconosciuto non rompe niente', () {
      expect(c(42), SkyCondition.cloudy);
    });
  });

  group('momento della giornata', () {
    final sunrise = DateTime(2026, 12, 7, 7, 30);
    final sunset = DateTime(2026, 12, 7, 16, 40);
    DayPhase at(int h, int m) =>
        SkyScene.phaseAt(DateTime(2026, 12, 7, h, m), sunrise, sunset);

    test('notte prima dell\'alba e dopo il tramonto', () {
      expect(at(3, 0), DayPhase.night);
      expect(at(7, 9), DayPhase.night); // 21 min prima dell'alba
      expect(at(22, 0), DayPhase.night);
    });

    test('ora dorata attorno ad alba e tramonto', () {
      expect(at(7, 10), DayPhase.golden); // 20 min prima: inizia
      expect(at(7, 30), DayPhase.golden);
      expect(at(8, 9), DayPhase.golden); // 39 min dopo
      expect(at(16, 0), DayPhase.golden); // 40 min prima del tramonto
      expect(at(16, 59), DayPhase.golden);
    });

    test('giorno pieno', () {
      expect(at(8, 10), DayPhase.day); // 40 min dopo l'alba: finita
      expect(at(12, 0), DayPhase.day);
      expect(at(15, 59), DayPhase.day);
    });

    test('dopo l\'ora dorata del tramonto è notte', () {
      expect(at(17, 0), DayPhase.night);
    });
  });

  group('dalla previsione vera', () {
    final json = jsonDecode(
      File('test/fixtures/forecast.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final weather = Weather.fromJson(json);

    test('il fuso orario viene letto', () {
      expect(weather.utcOffset, isNotNull);
    });

    test('a mezzogiorno nella città è giorno con il sole a metà', () {
      final d = weather.daily.first.date;
      final noon = DateTime(d.year, d.month, d.day, 12);
      final scene = SkyScene.from(weather, noon);
      expect(scene.phase, DayPhase.day);
      expect(scene.sunProgress, inInclusiveRange(0.3, 0.7));
    });

    test('senza fuso si usa is_day', () {
      final scene = SkyScene.from(weather, null);
      expect(
        scene.phase,
        weather.current.isDay ? DayPhase.day : DayPhase.night,
      );
    });

    test('ora della città dal fuso', () {
      final utc = DateTime.utc(2026, 12, 7, 23, 30);
      final local = weather.cityNow(utc)!;
      expect(
        local.difference(DateTime(2026, 12, 7, 23, 30)),
        weather.utcOffset,
      );
    });
  });
}
