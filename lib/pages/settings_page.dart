import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../state/weather_controller.dart';
import '../theme/app_style.dart';
import '../theme/theme_controller.dart';
import '../widgets/glass_panel.dart';
import '../models/sky_scene.dart';
import '../widgets/sky/sky_scope.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // °F, tema scuro e telefono lento vengono salvati sul dispositivo.
  // L'avviso pioggia per ora è solo un interruttore, senza notifiche.
  bool _rain = true;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final weather = WeatherScope.of(context);
    return ListView(
      padding: widget.padding,
      children: [
        const SizedBox(height: 12),
        Text('Impostazioni', style: text.titleLarge),
        const SizedBox(height: 16),
        GlassPanel(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
          child: Column(
            children: [
              _SwitchRow(
                label: 'Temperatura in °F',
                value: weather.fahrenheit,
                onChanged: (v) => weather.fahrenheit = v,
              ),
              _divider(),
              _SwitchRow(
                label: 'Tema scuro',
                value: darkMode.value,
                onChanged: (v) => darkMode.value = v,
              ),
              _divider(),
              _SwitchRow(
                label: 'Telefono lento',
                value: slowPhone.value,
                onChanged: (v) => slowPhone.value = v,
              ),
              _divider(),
              _SwitchRow(
                label: 'Avviso pioggia',
                value: _rain,
                onChanged: (v) => setState(() => _rain = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // solo nelle build di debug: non compare nell'APK di release
        if (kDebugMode) ...[const _SkyDebugPanel(), const SizedBox(height: 14)],
        GlassPanel(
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
                      'MeteoPec 0.2',
                      style: text.bodyMedium,
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text('Dati meteo: Open-Meteo.com', style: text.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }

  Widget _divider() => Divider(
    height: 1,
    color: context.style.palette.text.withValues(alpha: 0.25),
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(child: Text(label, style: text.titleMedium)),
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
        Widget chip(String label, bool on, VoidCallback onTap) =>
            GestureDetector(
              onTap: onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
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
