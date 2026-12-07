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

    // orario: si parte dall'ora in corso e si prendono 24 valori
    final h = json['hourly'] as Map<String, dynamic>;
    final hTimes = (h['time'] as List).cast<String>();
    final nowHour = (c['time'] as String).substring(0, 13); // "2026-12-07T14"
    var start = hTimes.indexWhere((t) => t.startsWith(nowHour));
    if (start < 0) start = 0;
    final hourly = <HourlyWeather>[
      for (var i = start; i < hTimes.length && i < start + 24; i++)
        HourlyWeather(
          time: DateTime.parse(hTimes[i]),
          temperature: _d(h['temperature_2m'][i]),
          code: WeatherCode((h['weather_code'][i] as num).toInt()),
          isDay: h['is_day'][i] == 1,
          rainChance: (h['precipitation_probability'][i] as num?)?.toInt() ?? 0,
        ),
    ];

    final d = json['daily'] as Map<String, dynamic>;
    final dTimes = (d['time'] as List).cast<String>();
    final daily = <DailyWeather>[
      for (var i = 0; i < dTimes.length; i++)
        DailyWeather(
          date: DateTime.parse(dTimes[i]),
          min: _d(d['temperature_2m_min'][i]),
          max: _d(d['temperature_2m_max'][i]),
          code: WeatherCode((d['weather_code'][i] as num).toInt()),
          sunrise: DateTime.parse(d['sunrise'][i] as String),
          sunset: DateTime.parse(d['sunset'][i] as String),
          rainChance:
              (d['precipitation_probability_max'][i] as num?)?.toInt() ?? 0,
        ),
    ];

    return Weather(
      current: current,
      hourly: hourly,
      daily: daily,
      fetchedAt: fetchedAt ?? DateTime.now(),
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
  });

  final DateTime time;
  final double temperature;
  final WeatherCode code;
  final bool isDay;
  final int rainChance; // %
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
  });

  final DateTime date;
  final double min;
  final double max;
  final WeatherCode code;
  final DateTime sunrise;
  final DateTime sunset;
  final int rainChance; // %
}

/// Open-Meteo a volte manda null (per esempio l'UV di notte su certi
/// modelli): meglio uno 0 che un crash.
double _d(Object? v) => (v as num?)?.toDouble() ?? 0;
