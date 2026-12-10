import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/weather_controller.dart';
import '../theme/app_style.dart';
import '../theme/theme_controller.dart';
import '../widgets/glass_panel.dart';
import '../models/sky_scene.dart';
import '../models/units.dart';
import '../utils/layout.dart';
import '../utils/spring.dart';
import '../version.dart';
import '../widgets/sky/sky_scope.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final layout = Layout.of(context);
    final title = [
      const SizedBox(height: 12),
      Text('Opzioni', style: text.titleLarge),
      const SizedBox(height: 16),
    ];
    final general = [
      _generalPanel(),
      const SizedBox(height: 14),
      // solo nelle build di debug: non compare nell'APK di release
      if (kDebugMode) ...[const _SkyDebugPanel(), const SizedBox(height: 14)],
    ];
    final units = [_unitsPanel(), const SizedBox(height: 14), _infoPanel()];
    return ListView(
      padding: layout.wide ? widget.padding : layout.center(widget.padding),
      children: [
        ...title,
        // in orizzontale: interruttori a sinistra, unità e info a destra
        if (layout.wide)
          TwoColumns(start: general, end: units)
        else ...[
          ...general,
          ...units,
        ],
      ],
    );
  }

  Widget _unitsPanel() {
    final text = Theme.of(context).textTheme;
    final weather = context.watch<WeatherController>();
    final u = weather.units;
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('UNITÀ DI MISURA', style: text.labelMedium),
          _ChoiceRow<bool>(
            label: 'Temperatura',
            options: const {false: '°C', true: '°F'},
            value: u.fahrenheit,
            onChanged: (v) => weather.fahrenheit = v,
          ),
          _divider(),
          _ChoiceRow<WindUnit>(
            label: 'Vento',
            options: {for (final w in WindUnit.values) w: w.label},
            value: u.wind,
            onChanged: (v) => weather.wind = v,
          ),
          _divider(),
          _ChoiceRow<PressureUnit>(
            label: 'Pressione',
            options: {for (final p in PressureUnit.values) p: p.label},
            value: u.pressure,
            onChanged: (v) => weather.pressure = v,
          ),
          _divider(),
          _ChoiceRow<RainUnit>(
            label: 'Pioggia',
            options: const {RainUnit.mm: 'mm', RainUnit.inch: 'pollici'},
            value: u.rain,
            onChanged: (v) => weather.rain = v,
          ),
        ],
      ),
    );
  }

  Widget _generalPanel() {
    final theme = context.watch<ThemeController>();
    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(
        children: [
          _SwitchRow(
            label: 'Tema scuro',
            value: theme.dark,
            onChanged: (v) => theme.dark = v,
          ),
          _divider(),
          _SwitchRow(
            label: 'Telefono lento',
            value: theme.slow,
            onChanged: (v) => theme.slow = v,
          ),
          // nel browser l'avviso pioggia non c'è (niente lavoro in background)
          if (!kIsWeb) ...[
            _divider(),
            _SwitchRow(
              label: 'Avviso pioggia',
              hint: 'Una notifica se piove entro un\'ora',
              value: context.watch<WeatherController>().rainAlert,
              onChanged: _setRainAlert,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _setRainAlert(bool on) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<WeatherController>().setRainAlert(on);
    if (ok) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text(
          'Senza il permesso per le notifiche l\'avviso non può partire',
        ),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(16, 0, 16, widget.padding.bottom - 12),
      ),
    );
  }

  Widget _infoPanel() {
    final text = Theme.of(context).textTheme;
    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Informazioni', style: text.titleMedium),
              const SizedBox(width: 12),
              // Expanded: su schermi stretti il testo va a capo invece
              // di uscire dal pannello
              Expanded(
                child: Text(
                  'MeteoPec $appVersion',
                  style: text.bodyMedium,
                  textAlign: TextAlign.right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Dati meteo: Open-Meteo.com', style: text.bodyMedium),
          Text('Radar: RainViewer · mappe: Esri', style: text.bodyMedium),
          Text(
            "Qualità dell'aria: Copernicus CAMS, via Open-Meteo",
            style: text.bodyMedium,
          ),
          Text('Nomi dei luoghi: OpenStreetMap', style: text.bodyMedium),
        ],
      ),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    color: context.style.palette.text.withValues(alpha: 0.25),
  );
}

/// Una misura e le sue unità: il nome a sinistra, le scelte a pillola a
/// destra (vanno a capo sotto il nome se non ci stanno).
class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(label, style: text.titleMedium),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final e in options.entries)
                _Pill(
                  label: e.value,
                  on: e.key == value,
                  onTap: () => onChanged(e.key),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pillola disegnata a mano: ChoiceChip di Material 3 qui ignorava il
/// colore e restava bianca, con il testo bianco illeggibile.
class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    return Pressable(
      scale: 0.92,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: on ? p.accent : p.text.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: text.bodyMedium?.copyWith(
            color: on ? const Color(0xFF14171A) : p.text,
            fontWeight: FontWeight.w600,
            shadows: on ? const [] : p.textShadows,
          ),
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    this.hint,
    required this.value,
    required this.onChanged,
  });

  final String label;

  /// riga piccola sotto il nome, se serve spiegare
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: text.titleMedium),
                  if (hint case final hint?)
                    Text(hint, style: text.labelMedium),
                ],
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: context.style.palette.text,
            activeTrackColor: context.style.palette.accent,
            inactiveThumbColor: context.style.palette.text,
            inactiveTrackColor: context.style.palette.text.withValues(
              alpha: 0.25,
            ),
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
        ],
      ),
    );
  }
}

/// Pannello di prova per i cieli: forza una condizione e un momento della
/// giornata invece di quelli veri. Esiste solo in debug.
class _SkyDebugPanel extends StatelessWidget {
  const _SkyDebugPanel();

  static const _conditions = {
    SkyCondition.clear: 'Sereno',
    SkyCondition.partlyCloudy: 'Poco nuvoloso',
    SkyCondition.cloudy: 'Nuvoloso',
    SkyCondition.fog: 'Nebbia',
    SkyCondition.rain: 'Pioggia',
    SkyCondition.snow: 'Neve',
    SkyCondition.storm: 'Temporale',
  };

  static const _phases = {
    DayPhase.day: 'Giorno',
    DayPhase.golden: 'Ora dorata',
    DayPhase.night: 'Notte',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    return ValueListenableBuilder(
      valueListenable: debugSkyOverride,
      builder: (context, forced, _) {
        void set(SkyCondition? c, DayPhase? ph) {
          if (c == null) {
            debugSkyOverride.value = null;
            return;
          }
          debugSkyOverride.value = SkyScene(
            condition: c,
            phase: ph ?? forced?.phase ?? DayPhase.day,
            intensity: 0.7,
            sunProgress: 0.4,
          );
        }

        // pillola disegnata a mano: ChoiceChip di Material 3 qui ignorava il
        // colore e restava bianca, con il testo bianco illeggibile
        Widget chip(String label, bool on, VoidCallback onTap) => Pressable(
          scale: 0.92,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: on ? p.accent : p.text.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              label,
              style: text.bodyMedium?.copyWith(
                color: on ? const Color(0xFF14171A) : p.text,
                fontWeight: FontWeight.w600,
                shadows: on ? const [] : p.textShadows,
              ),
            ),
          ),
        );

        return GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('CIELO DI PROVA (SOLO DEBUG)', style: text.labelMedium),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  chip('Reale', forced == null, () => set(null, null)),
                  for (final e in _conditions.entries)
                    chip(
                      e.value,
                      forced?.condition == e.key,
                      () => set(e.key, null),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final e in _phases.entries)
                    chip(
                      e.value,
                      forced?.phase == e.key,
                      () => set(forced?.condition ?? SkyCondition.clear, e.key),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
