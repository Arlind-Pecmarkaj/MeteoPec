import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/city.dart';
import '../models/nowcast.dart';
import '../models/weather.dart';
import '../state/weather_controller.dart';
import '../theme/app_style.dart';
import '../utils/format.dart';
import '../utils/layout.dart';
import '../utils/spring.dart';
import '../utils/phrases.dart';
import '../widgets/detail_list.dart';
import '../widgets/air_panel.dart';
import '../widgets/glass_panel.dart';
import '../widgets/location_error.dart';
import '../widgets/temp_line.dart';
import 'day_page.dart';

/// Meteo della città selezionata.
///
/// La prima schermata è il cielo, con la temperatura grande in basso a
/// sinistra come su un manifesto. Scorrendo: il racconto della giornata a
/// frasi (con la pioggia dei prossimi minuti), la linea delle 24 ore sul
/// cielo, i 7 giorni (toccandone uno si apre il dettaglio) e i dettagli.
/// Trascinando verso il basso si aggiorna.
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WeatherController>();
    final city = controller.selected;

    if (city == null) {
      return _Message(
        padding: padding,
        icon: Icons.travel_explore_rounded,
        title: 'Nessuna città',
        body: controller.location == null
            ? 'Cerca una città nella barra in alto per vederne il meteo.'
            : 'Cerca una città nella barra in alto, oppure usa la tua '
                  'posizione.',
        action: controller.location == null ? null : 'Usa la tua posizione',
        onAction: () => showLocationError(
          context,
          controller.useHere(),
          bottom: padding.bottom - 12,
        ),
      );
    }

    final state = controller.weatherOf(city);
    final weather = state.weather;

    // primo caricamento: non c'è ancora niente da mostrare
    if (weather == null) {
      if (state.error != null && !state.loading) {
        return _Message(
          padding: padding,
          icon: Icons.cloud_off_rounded,
          title: city.name,
          body: state.error!,
          action: 'Riprova',
          onAction: () => controller.refresh(city),
        );
      }
      return Center(
        child: CircularProgressIndicator(color: context.style.palette.accent),
      );
    }

    final f = controller.fahrenheit;
    final text = Theme.of(context).textTheme;
    final layout = Layout.of(context);

    final poster = _Poster(
      city: city,
      weather: weather,
      loading: state.loading,
      error: state.error,
      fahrenheit: f,
      onRetry: () => controller.refresh(city),
      compact: layout.wide,
    );

    final rest = <Widget>[
      _TodayCard(weather: weather, fahrenheit: f),
      const SizedBox(height: 26),
      Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text('PROSSIME 24 ORE', style: text.labelMedium),
      ),
      const SizedBox(height: 6),
      TempLine(hours: weather.hourly, fahrenheit: f, firstLabel: 'Ora'),
      const SizedBox(height: 18),
      _DailyPanel(
        days: weather.daily,
        fahrenheit: f,
        onOpen: (day) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DayPage(city: city, day: day, fahrenheit: f),
          ),
        ),
      ),
      const SizedBox(height: 14),
      _Details(weather: weather, fahrenheit: f),
      const SizedBox(height: 14),
      if (state.air case final air?) ...[
        AirPanel(air: air),
        const SizedBox(height: 14),
      ],
      Center(child: Text('Dati: Open-Meteo.com', style: text.labelMedium)),
    ];

    Widget list(EdgeInsets padding, List<Widget> children) => RefreshIndicator(
      onRefresh: () => controller.refresh(city),
      edgeOffset: padding.top,
      color: context.style.palette.accent,
      child: ListView(
        padding: padding,
        physics: const AlwaysScrollableScrollPhysics(),
        children: children,
      ),
    );

    if (!layout.wide) {
      return list(layout.center(padding), [
        poster,
        // aria tra il confronto con ieri e la scheda sotto
        const SizedBox(height: 32),
        ...rest,
      ]);
    }

    // In orizzontale il manifesto resta fermo a sinistra e il resto scorre
    // a destra. Il manifesto sta tutto dentro i margini delle barre, quindi
    // la sfocatura sotto le barre tocca solo la colonna che scorre. Se
    // l'altezza non basta si rimpicciolisce, non esce dallo schermo.
    return Row(
      children: [
        SizedBox(
          width: layout.size.width * 0.42,
          child: Padding(
            // il manifesto non scorre: può arrivare più vicino alle barre
            // della lista, fino al loro margine
            padding: EdgeInsets.fromLTRB(
              padding.left,
              padding.top - 14,
              0,
              padding.bottom - 14,
            ),
            child: LayoutBuilder(
              builder: (context, box) => Align(
                alignment: Alignment.topLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: SizedBox(width: box.maxWidth, child: poster),
                ),
              ),
            ),
          ),
        ),
        Expanded(child: list(padding.copyWith(left: Layout.columnGap), rest)),
      ],
    );
  }
}

/// La prima schermata: nome e data in alto, temperatura grande in basso a
/// sinistra, direttamente sul cielo.
class _Poster extends StatelessWidget {
  const _Poster({
    required this.city,
    required this.weather,
    required this.loading,
    required this.error,
    required this.fahrenheit,
    required this.onRetry,
    this.compact = false,
  });

  final City city;
  final Weather weather;
  final bool loading;
  final String? error;
  final bool fahrenheit;
  final VoidCallback onRetry;

  /// in orizzontale: temperatura e condizioni affiancate, vedi
  /// [_compactBody]
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final now = weather.current;
    String t(double c) => formatTemp(c, fahrenheit: fahrenheit);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (error != null) ...[
            _OfflineBanner(
              message: '$error · dati di ${formatAgo(weather.fetchedAt)}',
              onRetry: onRetry,
            ),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              // la posizione GPS si riconosce dalla freccia
              if (city.isHere) ...[
                Icon(
                  Icons.near_me_rounded,
                  size: 20,
                  color: context.style.palette.accent,
                ),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text(
                  city.name,
                  style: text.titleLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(
            '${formatLongDate(now.time)} · '
            '${loading ? 'aggiornamento…' : 'aggiornato ${formatAgo(weather.fetchedAt)}'}',
            style: text.labelMedium,
          ),
          if (compact) ...[
            const SizedBox(height: 6),
            _compactBody(context, t),
          ] else ...[
            // abbastanza spazio da lasciar vedere il cielo, non tanto da
            // staccare il nome dalla temperatura
            const SizedBox(height: 36),
            ..._tallBody(context, t),
          ],
        ],
      ),
    );
  }

  /// In orizzontale l'altezza è poca: la temperatura sta a sinistra e
  /// condizioni, massima e minima e confronto con ieri accanto, con i
  /// caratteri a grandezza normale invece che rimpiccioliti.
  Widget _compactBody(BuildContext context, String Function(double) t) {
    final text = Theme.of(context).textTheme;
    final now = weather.current;
    final today = weather.today;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          t(now.temperature),
          style: text.displayLarge?.copyWith(
            fontSize: 92,
            letterSpacing: -4,
            height: 1,
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                now.code.description,
                style: text.titleLarge?.copyWith(fontSize: 24),
              ),
              const SizedBox(height: 2),
              Text(
                'Max ${t(today.max)} · Min ${t(today.min)}',
                style: text.bodyLarge,
              ),
              if (weather.yesterdayTemp case final y?)
                Text(
                  compareWithYesterday(
                    now.temperature - y,
                    fahrenheit: fahrenheit,
                  ),
                  style: text.bodyMedium,
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _tallBody(BuildContext context, String Function(double) t) {
    final text = Theme.of(context).textTheme;
    final now = weather.current;
    final today = weather.today;
    return [
      // il testo grande non deve uscire dallo spazio: con un font di
      // sistema molto grande si rimpicciolisce
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          t(now.temperature),
          style: text.displayLarge?.copyWith(
            fontSize: 136,
            letterSpacing: -6,
            height: 0.95,
          ),
        ),
      ),
      Text(
        now.code.description,
        style: text.titleLarge?.copyWith(fontSize: 26),
      ),
      const SizedBox(height: 2),
      Text('Max ${t(today.max)} · Min ${t(today.min)}', style: text.bodyLarge),
      if (weather.yesterdayTemp case final y?)
        Text(
          compareWithYesterday(now.temperature - y, fahrenheit: fahrenheit),
          style: text.bodyMedium,
        ),
    ];
  }
}

/// La giornata raccontata a frasi, e sotto la pioggia dei prossimi minuti.
class _TodayCard extends StatelessWidget {
  const _TodayCard({required this.weather, required this.fahrenheit});

  final Weather weather;
  final bool fahrenheit;

  /// Frase sulla pioggia nelle prossime 2 ore, o null se non serve: c'è se
  /// piove a breve, oppure se oggi è prevista pioggia (allora è utile
  /// sapere che per un po' si è tranquilli). Con dati vecchi (offline) i
  /// quarti d'ora sono passati: meglio non dire niente.
  static String? rainSoon(Weather w) {
    final n = w.nowcast;
    if (n.steps.isEmpty) return null;
    if (DateTime.now().difference(w.fetchedAt).inMinutes > 45) return null;
    final now = w.cityNow() ?? w.current.time;
    return n.summary(now) ??
        (w.today.rainChance >= 30
            ? 'Niente pioggia nelle prossime 2 ore'
            : null);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    final soon = rainSoon(weather);
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('OGGI', style: text.labelMedium),
          const SizedBox(height: 8),
          Text(
            todaySentence(weather, fahrenheit: fahrenheit),
            style: text.titleLarge?.copyWith(fontSize: 21, height: 1.3),
          ),
          if (soon != null) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: p.text.withValues(alpha: 0.2)),
            const SizedBox(height: 14),
            _RainSoon(nowcast: weather.nowcast, summary: soon),
          ],
        ],
      ),
    );
  }
}

/// Pioggia nelle prossime 2 ore: una frase e una barra per quarto d'ora.
class _RainSoon extends StatelessWidget {
  const _RainSoon({required this.nowcast, required this.summary});

  final Nowcast nowcast;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    final steps = nowcast.steps;
    final snow = steps.any((s) => s.wet && s.snow);
    // la barra piena è almeno 1 mm in un quarto d'ora (pioggia moderata):
    // così due gocce non sembrano un diluvio
    final top = nowcast.peak < 1 ? 1.0 : nowcast.peak;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              snow ? Icons.ac_unit_rounded : Icons.umbrella_rounded,
              size: 20,
              color: nowcast.anyRain ? p.accent : p.text,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(summary, style: text.titleMedium)),
          ],
        ),
        if (nowcast.anyRain) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 36,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < steps.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: Container(
                      // anche senza pioggia resta un trattino, così si vede
                      // la linea del tempo
                      height: 3 + 33 * (steps[i].mm / top).clamp(0.0, 1.0),
                      decoration: BoxDecoration(
                        color: p.text.withValues(
                          alpha: steps[i].wet ? 0.85 : 0.25,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ora', style: text.labelMedium),
              Text('+1 h', style: text.labelMedium),
              Text('+2 h', style: text.labelMedium),
            ],
          ),
        ],
      ],
    );
  }
}

/// Pagina vuota o di errore, centrata, con un tasto facoltativo.
class _Message extends StatelessWidget {
  const _Message({
    required this.padding,
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.onAction,
  });

  final EdgeInsets padding;
  final IconData icon;
  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    return Padding(
      padding: padding,
      child: Center(
        child: GlassPanel(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 44, color: p.text),
              const SizedBox(height: 12),
              Text(title, style: text.titleLarge),
              const SizedBox(height: 6),
              Text(body, style: text.bodyMedium, textAlign: TextAlign.center),
              if (action != null) ...[
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: onAction,
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: const Color(0xFF14171A),
                  ),
                  child: Text(action!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Avviso che i dati mostrati sono quelli salvati perché la rete non va.
class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    return GlassPanel(
      radius: 20,
      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 20, color: p.accent),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: text.bodyMedium)),
          IconButton(
            onPressed: onRetry,
            icon: Icon(Icons.refresh_rounded, color: p.text),
            tooltip: 'Riprova',
          ),
        ],
      ),
    );
  }
}

class _DailyPanel extends StatelessWidget {
  const _DailyPanel({
    required this.days,
    required this.fahrenheit,
    required this.onOpen,
  });

  final List<DailyWeather> days;
  final bool fahrenheit;
  final ValueChanged<DailyWeather> onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // estremi della settimana: servono a posizionare le barre delle temperature
    final weekMin = days.map((d) => d.min).reduce((a, b) => a < b ? a : b);
    final weekMax = days.map((d) => d.max).reduce((a, b) => a > b ? a : b);
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PROSSIMI ${days.length} GIORNI', style: text.labelMedium),
          const SizedBox(height: 6),
          for (var i = 0; i < days.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: context.style.palette.text.withValues(alpha: 0.25),
              ),
            // tutta la riga è toccabile, anche gli spazi vuoti
            Pressable(
              scale: 0.98,
              onTap: () => onOpen(days[i]),
              child: _DayRow(
                day: days[i],
                today: i == 0,
                weekMin: weekMin,
                weekMax: weekMax,
                fahrenheit: fahrenheit,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DayRow extends StatelessWidget {
  const _DayRow({
    required this.day,
    required this.today,
    required this.weekMin,
    required this.weekMax,
    required this.fahrenheit,
  });

  final DailyWeather day;
  final bool today;
  final double weekMin;
  final double weekMax;
  final bool fahrenheit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    final span = (weekMax - weekMin).abs() < 0.1 ? 1.0 : weekMax - weekMin;
    final from = (day.min - weekMin) / span;
    final to = (day.max - weekMin) / span;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          // giorno della settimana e, sotto, giorno e mese
          SizedBox(
            width: 56,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatDay(day.date, today: today),
                  style: text.titleMedium,
                ),
                Text(formatShortDate(day.date), style: text.labelMedium),
              ],
            ),
          ),
          SizedBox(
            width: 34,
            child: Icon(
              day.code.icon(),
              color: day.code.isSunny ? p.accent : p.text,
              size: 24,
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              day.rainChance >= 20 ? '${day.rainChance}%' : '',
              style: text.labelMedium,
            ),
          ),
          SizedBox(
            width: 38,
            child: Text(
              formatTemp(day.min, fahrenheit: fahrenheit),
              textAlign: TextAlign.right,
              style: text.bodyLarge?.copyWith(
                color: p.text.withValues(alpha: 0.7),
              ),
            ),
          ),
          const SizedBox(width: 10),
          // barra della temperatura: dove sta il giorno rispetto alla settimana
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Container(
                height: 5,
                decoration: BoxDecoration(
                  color: p.text.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(3),
                ),
                alignment: Alignment.centerLeft,
                child: Container(
                  margin: EdgeInsets.only(left: box.maxWidth * from),
                  width: (box.maxWidth * (to - from)).clamp(5, box.maxWidth),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: LinearGradient(
                      colors: [p.text.withValues(alpha: 0.55), p.accent],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 38,
            child: Text(
              formatTemp(day.max, fahrenheit: fahrenheit),
              style: text.titleMedium,
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: p.text.withValues(alpha: 0.6),
          ),
        ],
      ),
    );
  }
}

/// I dettagli di adesso, ognuno con due parole che dicono se è tanto o poco.
class _Details extends StatelessWidget {
  const _Details({required this.weather, required this.fahrenheit});

  final Weather weather;
  final bool fahrenheit;

  @override
  Widget build(BuildContext context) {
    final now = weather.current;
    final units = context.watch<WeatherController>().units;
    final today = weather.today;
    return DetailList(
      title: 'ADESSO',
      items: [
        DetailItem(
          icon: Icons.thermostat_rounded,
          label: 'Percepita',
          note: feelsPhrase(now.feelsLike, now.temperature),
          value: formatTemp(now.feelsLike, fahrenheit: fahrenheit),
        ),
        DetailItem(
          icon: Icons.air_rounded,
          label: 'Vento',
          note: windPhrase(now.windSpeed),
          value: units.wind.format(now.windSpeed),
        ),
        DetailItem(
          icon: Icons.water_drop_outlined,
          label: 'Umidità',
          note: humidityPhrase(now.humidity),
          value: '${now.humidity}%',
        ),
        DetailItem(
          icon: Icons.wb_sunny_outlined,
          label: 'Indice UV',
          note: uvPhrase(now.uvIndex),
          value: now.uvIndex.round().toString(),
          accent: now.uvIndex >= 6,
        ),
        DetailItem(
          icon: Icons.speed_rounded,
          label: 'Pressione',
          note: pressurePhrase(now.pressure),
          value: units.pressure.format(now.pressure),
        ),
        DetailItem(
          icon: Icons.wb_twilight_rounded,
          label: 'Alba e tramonto',
          note: daylightPhrase(today.sunrise, today.sunset),
          value: '${formatTime(today.sunrise)} · ${formatTime(today.sunset)}',
          accent: true,
        ),
      ],
    );
  }
}
