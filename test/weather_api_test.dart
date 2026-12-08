// Prova i modelli contro le risposte vere di Open-Meteo (serve internet).
// Si lancia con: flutter test test/weather_api_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:meteo_pec/models/weather.dart';
import 'package:meteo_pec/services/weather_api.dart';
import 'package:meteo_pec/utils/format.dart';

void main() {
  final api = WeatherApi();

  test('la ricerca trova Bologna con le coordinate', () async {
    final results = await api.searchCities('Bologna');
    expect(results, isNotEmpty);
    final bologna = results.first;
    expect(bologna.name, 'Bologna');
    expect(bologna.latitude, closeTo(44.49, 0.1));
    expect(bologna.subtitle, contains('Italia'));
  });

  test('una ricerca senza risultati dà una lista vuota', () async {
    expect(await api.searchCities('xqzxqzxqz'), isEmpty);
  });

  test('la previsione si legge tutta', () async {
    final city = (await api.searchCities('Roma')).first;
    final w = Weather.fromJson(await api.forecast(city));
    expect(w.hourly.length, greaterThanOrEqualTo(20));
    expect(w.daily.length, 7);
    expect(w.current.code.description, isNot('Sconosciuto'));
    expect(w.current.temperature, inInclusiveRange(-30, 50));
    // prima ora della lista = ora in corso nella città
    expect(w.hourly.first.time.hour, w.current.time.hour);
    // con past_days=1: ieri c'è, ma la lista dei giorni parte da oggi
    expect(w.yesterdayTemp, isNotNull);
    expect(w.today.date.day, w.current.time.day);
    // pioggia a quarti d'ora: 8 valori, il primo è quello in corso
    expect(w.nowcast.steps.length, 8);
    expect(w.nowcast.steps.first.time.isAfter(w.current.time), isFalse);
    // ignore: avoid_print
    print(
      '${city.name}: ${formatTemp(w.current.temperature, fahrenheit: false)} '
      '${w.current.code.description}, alba ${formatTime(w.today.sunrise)}',
    );
  });

  test('conversione in Fahrenheit', () {
    expect(formatTemp(0, fahrenheit: true), '32°');
    expect(formatTemp(100, fahrenheit: true), '212°');
    expect(formatTemp(-0.4, fahrenheit: false), '0°');
  });
}
