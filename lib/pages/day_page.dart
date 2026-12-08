import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/city.dart';
import '../models/weather.dart';
import '../theme/app_style.dart';
import '../utils/format.dart';
import '../utils/phrases.dart';
import '../widgets/detail_list.dart';
import '../widgets/edge_blur.dart';
import '../widgets/glass_panel.dart';
import '../widgets/sky/sky_scope.dart';
import '../widgets/sky_background.dart';
import '../widgets/temp_line.dart';

/// Dettaglio di un giorno: com'è, ora per ora, pioggia, vento, sole.
///
/// È una pagina a sé sopra la Home (si chiude col tasto indietro), quindi
/// sta fuori dallo SkyScope e dallo strato di vetro della schermata
/// principale: ha i suoi. Lo SkyScope ricalcola la stessa scena del cielo
/// dalla città selezionata.
class DayPage extends StatefulWidget {
  const DayPage({
    super.key,
    required this.city,
    required this.day,
    required this.fahrenheit,
  });

  final City city;
  final DailyWeather day;
  final bool fahrenheit;

  @override
  State<DayPage> createState() => _DayPageState();
}

class _DayPageState extends State<DayPage> {
  /// quanto è scorsa la pagina, da 0 (in cima) a 1 (40 px e oltre): accende
  /// la sfocatura sotto l'intestazione
  final _scrolled = ValueNotifier<double>(0);

  City get city => widget.city;
  DailyWeather get day => widget.day;
  bool get fahrenheit => widget.fahrenheit;

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.of(context).padding;
    final d = context.style.dims;
    // fondo dell'intestazione fissa (tasto indietro alto 48)
    final header = safe.top + d.searchTop + 48;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: SkyScope(
          child: Stack(
            children: [
              const Positioned.fill(child: SkyBackground()),
              Positioned.fill(
                child: NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n.depth == 0) {
                      _scrolled.value = (n.metrics.pixels / 40).clamp(0, 1);
                    }
                    return false;
                  },
                  child: GlassLayer(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        d.screenPadding,
                        header + 24,
                        d.screenPadding,
                        safe.bottom + 28,
                      ),
                      children: _content(context),
                    ),
                  ),
                ),
              ),
              // sotto l'intestazione fissa il contenuto che scorre si sfoca,
              // come sotto la barra di ricerca della Home. Spenta a riposo,
              // se no sfocherebbe la parte alta del contenuto.
              if (!context.style.simple)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: ValueListenableBuilder(
                    valueListenable: _scrolled,
                    builder: (context, s, _) => s == 0
                        ? const SizedBox.shrink()
                        : BackdropGroup(
                            child: EdgeBlur(
                              size: header + d.edgeBlurLength,
                              solid: header,
                              maxSigma: d.edgeBlur * s,
                            ),
                          ),
                  ),
                ),
              Positioned(
                top: safe.top + d.searchTop,
                left: d.screenPadding,
                right: d.screenPadding,
                child: GlassLayer(child: _header(context)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// tasto indietro, data e città: restano fermi in alto
  Widget _header(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    return Row(
      children: [
        // tasto indietro di vetro, come le barre
        SizedBox(
          width: 48,
          height: 48,
          child: GlassSurface(
            radius: 24,
            bar: true,
            child: IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.arrow_back_rounded, color: p.text),
              tooltip: 'Indietro',
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatLongDate(day.date),
                style: text.titleLarge?.copyWith(fontSize: 22),
              ),
              Text(city.name, style: text.labelMedium),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    String t(double c) => formatTemp(c, fahrenheit: fahrenheit);
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            Icon(
              day.code.icon(),
              size: 64,
              color: day.code.isSunny ? p.accent : p.text,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    day.code.description,
                    style: text.titleLarge?.copyWith(fontSize: 26),
                  ),
                  Text(
                    'Max ${t(day.max)} · Min ${t(day.min)}',
                    style: text.bodyLarge,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      GlassPanel(
        child: SizedBox(
          width: double.infinity,
          child: Text(
            daySentence(day),
            style: text.titleLarge?.copyWith(fontSize: 21, height: 1.3),
          ),
        ),
      ),
      if (day.hours.length >= 2) ...[
        const SizedBox(height: 26),
        Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Text('ORA PER ORA', style: text.labelMedium),
        ),
        const SizedBox(height: 6),
        TempLine(hours: day.hours, fahrenheit: fahrenheit),
      ],
      const SizedBox(height: 18),
      DetailList(
        items: [
          DetailItem(
            icon: day.code.isSnow
                ? Icons.ac_unit_rounded
                : Icons.water_drop_outlined,
            label: day.code.isSnow ? 'Neve' : 'Pioggia',
            note: switch (day.rainMm) {
              final mm? when mm >= 0.1 =>
                '${mm.toStringAsFixed(1).replaceAll('.', ',')} mm in tutto',
              _ => 'niente di misurabile',
            },
            value: '${day.rainChance}%',
          ),
          if (day.windMax case final w?)
            DetailItem(
              icon: Icons.air_rounded,
              label: 'Vento massimo',
              note: windPhrase(w),
              value: '${w.round()} km/h',
            ),
          if (day.uvMax case final uv?)
            DetailItem(
              icon: Icons.wb_sunny_outlined,
              label: 'Indice UV massimo',
              note: uvPhrase(uv),
              value: uv.round().toString(),
              accent: uv >= 6,
            ),
          DetailItem(
            icon: Icons.wb_twilight_rounded,
            label: 'Alba e tramonto',
            note: daylightPhrase(day.sunrise, day.sunset),
            value: '${formatTime(day.sunrise)} · ${formatTime(day.sunset)}',
            accent: true,
          ),
        ],
      ),
    ];
  }
}
