import 'package:flutter/material.dart';

import '../models/weather.dart';
import '../state/weather_controller.dart';
import '../theme/app_style.dart';
import '../utils/format.dart';
import '../widgets/edge_blur.dart';
import '../widgets/glass_panel.dart';

/// Meteo della città selezionata: attuale, prossime ore, 7 giorni e dettagli.
/// Trascinando verso il basso si aggiorna.
class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final controller = WeatherScope.of(context);
    final city = controller.selected;
    final text = Theme.of(context).textTheme;

    if (city == null) {
      return _Message(
        padding: padding,
        icon: Icons.travel_explore_rounded,
        title: 'Nessuna città',
        body: 'Cerca una città nella barra in alto per vederne il meteo.',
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
    String t(double c) => formatTemp(c, fahrenheit: f);
    final now = weather.current;
    final today = weather.today;

    return RefreshIndicator(
      onRefresh: () => controller.refresh(city),
      edgeOffset: padding.top,
      color: context.style.palette.accent,
      child: ListView(
        padding: padding,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (state.error != null)
            _OfflineBanner(
              message:
                  '${state.error} · dati di ${formatAgo(weather.fetchedAt)}',
              onRetry: () => controller.refresh(city),
            ),
          const SizedBox(height: 12),
          Center(child: Text(city.name, style: text.titleLarge)),
          const SizedBox(height: 6),
          Center(child: Text(t(now.temperature), style: text.displayLarge)),
          const SizedBox(height: 6),
          Center(child: Text(now.code.description, style: text.titleMedium)),
          const SizedBox(height: 2),
          Center(
            child: Text(
              'Max ${t(today.max)}  Min ${t(today.min)}',
              style: text.bodyMedium,
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              state.loading
                  ? 'Aggiornamento…'
                  : 'Aggiornato ${formatAgo(weather.fetchedAt)}',
              style: text.labelMedium,
            ),
          ),
          const SizedBox(height: 24),
          _HourlyPanel(hours: weather.hourly, fahrenheit: f),
          const SizedBox(height: 14),
          _DailyPanel(days: weather.daily, fahrenheit: f),
          const SizedBox(height: 14),
          _TileRow(
            _DetailTile(
              icon: Icons.thermostat_rounded,
              label: 'PERCEPITA',
              value: t(now.feelsLike),
            ),
            _DetailTile(
              icon: Icons.water_drop_outlined,
              label: 'UMIDITÀ',
              value: '${now.humidity}%',
            ),
          ),
          const SizedBox(height: 14),
          _TileRow(
            _DetailTile(
              icon: Icons.air_rounded,
              label: 'VENTO',
              value: '${now.windSpeed.round()} km/h',
            ),
            _DetailTile(
              icon: Icons.speed_rounded,
              label: 'PRESSIONE',
              value: '${now.pressure} hPa',
            ),
          ),
          const SizedBox(height: 14),
          _TileRow(
            _DetailTile(
              icon: Icons.wb_sunny_outlined,
              label: 'INDICE UV',
              value: now.uvIndex.round().toString(),
              accent: now.uvIndex >= 6,
            ),
            _DetailTile(
              icon: Icons.umbrella_rounded,
              label: 'PIOGGIA OGGI',
              value: '${today.rainChance}%',
            ),
          ),
          const SizedBox(height: 14),
          _TileRow(
            _DetailTile(
              icon: Icons.wb_twilight_rounded,
              label: 'ALBA',
              value: formatTime(today.sunrise),
              accent: true,
            ),
            _DetailTile(
              icon: Icons.nights_stay_outlined,
              label: 'TRAMONTO',
              value: formatTime(today.sunset),
            ),
          ),
          const SizedBox(height: 14),
          Center(child: Text('Dati: Open-Meteo.com', style: text.labelMedium)),
        ],
      ),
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

class _HourlyPanel extends StatefulWidget {
  const _HourlyPanel({required this.hours, required this.fahrenheit});

  final List<HourlyWeather> hours;
  final bool fahrenheit;

  @override
  State<_HourlyPanel> createState() => _HourlyPanelState();
}

class _HourlyPanelState extends State<_HourlyPanel> {
  final _controller = ScrollController();
  bool _left = false;
  bool _right = true;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_update);
  }

  // la sfocatura compare da un lato solo se da quel lato c'è altro da vedere
  void _update() {
    final p = _controller.position;
    final left = p.pixels > 2;
    final right = p.pixels < p.maxScrollExtent - 2;
    if (left != _left || right != _right) {
      setState(() {
        _left = left;
        _right = right;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final style = context.style;
    final hours = widget.hours;
    return GlassPanel(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text('PROSSIME 24 ORE', style: text.labelMedium),
          ),
          const SizedBox(height: 12),
          // la lista parte a 10 px dal bordo: così la sfocatura non
          // sbava sul contorno scuro del vetro
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: SizedBox(
              height: 108,
              // una sola copia dello schermo per le due sfocature laterali
              child: BackdropGroup(
                child: Stack(
                  children: [
                    ListView.separated(
                      controller: _controller,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: hours.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 20),
                      itemBuilder: (_, i) {
                        final h = hours[i];
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              i == 0 ? 'Ora' : twoDigits(h.time.hour),
                              style: text.bodyMedium,
                            ),
                            Icon(
                              h.code.icon(isDay: h.isDay),
                              color: h.code.isSunny && h.isDay
                                  ? style.palette.accent
                                  : style.palette.text,
                              size: 28,
                            ),
                            // probabilità di pioggia, solo se vale la pena
                            Text(
                              h.rainChance >= 20 ? '${h.rainChance}%' : '',
                              style: text.labelMedium,
                            ),
                            Text(
                              formatTemp(
                                h.temperature,
                                fahrenheit: widget.fahrenheit,
                              ),
                              style: text.titleMedium,
                            ),
                          ],
                        );
                      },
                    ),
                    if (!style.simple && _left)
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        child: EdgeBlur(
                          axis: Axis.horizontal,
                          size: 30,
                          maxSigma: style.dims.edgeBlur,
                        ),
                      ),
                    if (!style.simple && _right)
                      Positioned(
                        right: 0,
                        top: 0,
                        bottom: 0,
                        child: EdgeBlur(
                          axis: Axis.horizontal,
                          size: 30,
                          maxSigma: style.dims.edgeBlur,
                          fromStart: false,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyPanel extends StatelessWidget {
  const _DailyPanel({required this.days, required this.fahrenheit});

  final List<DailyWeather> days;
  final bool fahrenheit;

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
            _DayRow(
              day: days[i],
              today: i == 0,
              weekMin: weekMin,
              weekMax: weekMax,
              fahrenheit: fahrenheit,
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
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              formatDay(day.date, today: today),
              style: text.titleMedium,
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
            width: 44,
            child: Text(
              day.rainChance >= 20 ? '${day.rainChance}%' : '',
              style: text.labelMedium,
            ),
          ),
          SizedBox(
            width: 40,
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
            width: 40,
            child: Text(
              formatTemp(day.max, fahrenheit: fahrenheit),
              style: text.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _TileRow extends StatelessWidget {
  const _TileRow(this.a, this.b);

  final Widget a;
  final Widget b;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: a),
      const SizedBox(width: 14),
      Expanded(child: b),
    ],
  );
}

class _DetailTile extends StatelessWidget {
  const _DetailTile({
    required this.icon,
    required this.label,
    required this.value,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GlassPanel(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: accent
                    ? context.style.palette.accent
                    : context.style.palette.text,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: text.labelMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(value, style: text.titleLarge?.copyWith(fontSize: 26)),
        ],
      ),
    );
  }
}
