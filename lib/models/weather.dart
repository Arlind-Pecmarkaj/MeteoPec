import '../utils/format.dart';
import 'nowcast.dart';
import 'weather_code.dart';

/// Il meteo di una città, già ripulito dalla risposta di Open-Meteo.
/// Le temperature sono sempre in °C: la conversione in °F si fa solo
/// quando si mostrano (vedi utils/format.dart).
class Weather {
  const Weather({
    required this.current,
    required this.hourly,
    required this.daily,
    required this.fetchedAt,
    this.utcOffset,
    this.nowcast = const Nowcast([]),
    this.yesterdayTemp,
  });

  final CurrentWeather current;

  /// le prossime 24 ore, a partire da quella in corso
  final List<HourlyWeather> hourly;

  /// oggi e i 6 giorni successivi
  final List<DailyWeather> daily;

  /// quando è stato scaricato: serve a dire "aggiornato alle ..." e a capire
  /// se si sta guardando la copia salvata
  final DateTime fetchedAt;

  /// fuso orario della città (utc_offset_seconds). Serve a sapere che ore
  /// sono là adesso, per il cielo. Può mancare nei dati salvati vecchi.
  final Duration? utcOffset;

  /// pioggia nelle prossime 2 ore a quarti d'ora. Vuoto nei dati salvati
  /// da una versione vecchia dell'app.
  final Nowcast nowcast;

  /// temperatura di ieri alla stessa ora, null se manca (dati vecchi)
  final double? yesterdayTemp;

  /// Ora attuale nella città, senza fuso: si confronta direttamente con
  /// alba e tramonto, che arrivano anche loro senza fuso. null se non si
  /// conosce il fuso.
  DateTime? cityNow([DateTime? now]) {
    final offset = utcOffset;
    if (offset == null) return null;
    final t = (now ?? DateTime.now()).toUtc().add(offset);
    return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
  }

  /// Legge la risposta di /v1/forecast (vedi WeatherApi.forecast).
  /// Gli orari arrivano già nel fuso della città (timezone=auto), senza
  /// offset: DateTime.parse li tratta come ora locale, ed è quello che
  /// serve per mostrarli così come sono.
  factory Weather.fromJson(Map<String, dynamic> json, {DateTime? fetchedAt}) {
    final c = json['current'] as Map<String, dynamic>;
    final current = CurrentWeather(
      time: DateTime.parse(c['time'] as String),
      temperature: _d(c['temperature_2m']),
      feelsLike: _d(c['apparent_temperature']),
      humidity: _d(c['relative_humidity_2m']).round(),
      windSpeed: _d(c['wind_speed_10m']),
      pressure: _d(c['pressure_msl']).round(),
      uvIndex: _d(c['uv_index']),
      code: WeatherCode((c['weather_code'] as num).toInt()),
      isDay: c['is_day'] == 1,
    );

    // orario: tutte le ore da oggi a mezzanotte in poi (per il dettaglio
    // dei giorni), e le 24 a partire da quella in corso per la Home.
    // precipitation e wind_speed_10m mancano nei dati salvati da versioni
    // vecchie: si leggono come liste facoltative.
    final h = json['hourly'] as Map<String, dynamic>;
    final hTimes = (h['time'] as List).cast<String>();
    final hRain = h['precipitation'] as List?;
    final hWind = h['wind_speed_10m'] as List?;
    final nowHour = (c['time'] as String).substring(0, 13); // "2026-12-07T14"
    final todayKey = nowHour.substring(0, 10); // "2026-12-07"
    final allHours = <HourlyWeather>[
      for (var i = 0; i < hTimes.length; i++)
        if (hTimes[i].compareTo(todayKey) >= 0)
          HourlyWeather(
            time: DateTime.parse(hTimes[i]),
            temperature: _d(h['temperature_2m'][i]),
            code: WeatherCode((h['weather_code'][i] as num).toInt()),
            isDay: h['is_day'][i] == 1,
            rainChance:
                (h['precipitation_probability'][i] as num?)?.toInt() ?? 0,
            rainMm: _d(hRain?[i]),
            windSpeed: _d(hWind?[i]),
          ),
    ];
    var start = allHours.indexWhere(
      (x) => x.time.day == current.time.day && x.time.hour == current.time.hour,
    );
    if (start < 0) start = 0;
    final hourly = allHours.skip(start).take(24).toList();

    // ieri alla stessa ora: con past_days=1 l'orario parte da ieri a
    // mezzanotte. Si cerca per data e ora, non contando 24 posizioni
    // indietro, che col cambio dell'ora sbaglierebbe.
    final yesterday = DateTime.parse('$nowHour:00')
        .subtract(const Duration(days: 1));
    final yKey =
        '${yesterday.year}-${twoDigits(yesterday.month)}-'
        '${twoDigits(yesterday.day)}T${twoDigits(yesterday.hour)}';
    final yIndex = hTimes.indexWhere((t) => t.startsWith(yKey));
    final yesterdayTemp = yIndex < 0
        ? null
        : (h['temperature_2m'][yIndex] as num?)?.toDouble();

    // pioggia a quarti d'ora, da quello in corso in poi
    final nowcast = <RainStep>[];
    final m = json['minutely_15'] as Map<String, dynamic>?;
    if (m != null) {
      final current = DateTime.parse(c['time'] as String);
      final mTimes = (m['time'] as List).cast<String>();
      for (var i = 0; i < mTimes.length; i++) {
        if (nowcast.length == Nowcast.length) break;
        final t = DateTime.parse(mTimes[i]);
        if (t.isBefore(current)) continue;
        // è neve se lo dice il codice meteo dell'ora di quel quarto d'ora
        final hour = hourly.where(
          (x) => x.time.day == t.day && x.time.hour == t.hour,
        );
        nowcast.add(
          RainStep(
            t,
            _d(m['precipitation'][i]),
            snow: hour.isNotEmpty && hour.first.code.isSnow,
          ),
        );
      }
    }

    // giornaliero: con past_days=1 il primo giorno è ieri, si salta
    final d = json['daily'] as Map<String, dynamic>;
    final dTimes = (d['time'] as List).cast<String>();
    final dRain = d['precipitation_sum'] as List?;
    final dWind = d['wind_speed_10m_max'] as List?;
    final dUv = d['uv_index_max'] as List?;
    final daily = <DailyWeather>[
      for (var i = 0; i < dTimes.length; i++)
        if (dTimes[i].compareTo(todayKey) >= 0)
          DailyWeather(
            date: DateTime.parse(dTimes[i]),
            min: _d(d['temperature_2m_min'][i]),
            max: _d(d['temperature_2m_max'][i]),
            code: WeatherCode((d['weather_code'][i] as num).toInt()),
            sunrise: DateTime.parse(d['sunrise'][i] as String),
            sunset: DateTime.parse(d['sunset'][i] as String),
            rainChance:
                (d['precipitation_probability_max'][i] as num?)?.toInt() ?? 0,
            rainMm: (dRain?[i] as num?)?.toDouble(),
            windMax: (dWind?[i] as num?)?.toDouble(),
            uvMax: (dUv?[i] as num?)?.toDouble(),
            hours: [
              for (final x in allHours)
                if (_sameDay(x.time, DateTime.parse(dTimes[i]))) x,
            ],
          ),
    ];

    return Weather(
      current: current,
      hourly: hourly,
      daily: daily,
      fetchedAt: fetchedAt ?? DateTime.now(),
      nowcast: Nowcast(nowcast),
      yesterdayTemp: yesterdayTemp,
      utcOffset: switch (json['utc_offset_seconds']) {
        final num s => Duration(seconds: s.toInt()),
        _ => null,
      },
    );
  }

  /// minima e massima di oggi, per la riga sotto la temperatura
  DailyWeather get today => daily.first;
}

class CurrentWeather {
  const CurrentWeather({
    required this.time,
    required this.temperature,
    required this.feelsLike,
    required this.humidity,
    required this.windSpeed,
    required this.pressure,
    required this.uvIndex,
    required this.code,
    required this.isDay,
  });

  final DateTime time;
  final double temperature;
  final double feelsLike;
  final int humidity; // %
  final double windSpeed; // km/h
  final int pressure; // hPa, al livello del mare
  final double uvIndex;
  final WeatherCode code;
  final bool isDay;
}

class HourlyWeather {
  const HourlyWeather({
    required this.time,
    required this.temperature,
    required this.code,
    required this.isDay,
    required this.rainChance,
    this.rainMm = 0,
    this.windSpeed = 0,
  });

  final DateTime time;
  final double temperature;
  final WeatherCode code;
  final bool isDay;
  final int rainChance; // %
  final double rainMm; // mm caduti nell'ora
  final double windSpeed; // km/h
}

class DailyWeather {
  const DailyWeather({
    required this.date,
    required this.min,
    required this.max,
    required this.code,
    required this.sunrise,
    required this.sunset,
    required this.rainChance,
    this.rainMm,
    this.windMax,
    this.uvMax,
    this.hours = const [],
  });

  final DateTime date;
  final double min;
  final double max;
  final WeatherCode code;
  final DateTime sunrise;
  final DateTime sunset;
  final int rainChance; // %

  // null nei dati salvati da versioni vecchie dell'app
  final double? rainMm; // mm in tutto il giorno
  final double? windMax; // km/h
  final double? uvMax;

  /// le ore del giorno, da mezzanotte (oggi: da mezzanotte, anche passate)
  final List<HourlyWeather> hours;
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Open-Meteo a volte manda null (per esempio l'UV di notte su certi
/// modelli): meglio uno 0 che un crash.
double _d(Object? v) => (v as num?)?.toDouble() ?? 0;
