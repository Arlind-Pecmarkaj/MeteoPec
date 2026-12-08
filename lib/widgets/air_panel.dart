import 'package:flutter/material.dart';

import '../models/air_quality.dart';
import '../theme/app_style.dart';
import 'glass_panel.dart';

/// Qualità dell'aria nella Home: l'indice europeo con il suo livello e un
/// consiglio, la scala colorata con il segno di dove siamo, gli inquinanti
/// principali e, se ci sono, i pollini.
class AirPanel extends StatelessWidget {
  const AirPanel({super.key, required this.air});

  final AirQuality air;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    final level = air.level;
    final pollen = air.pollen == null ? null : air.pollenNow;

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('ARIA', style: text.labelMedium),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '${air.aqi}',
                style: text.titleLarge?.copyWith(
                  fontSize: 40,
                  fontWeight: FontWeight.w300,
                  height: 1,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(level.label, style: text.titleMedium),
                    Text(level.advice, style: text.labelMedium),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Scale(aqi: air.aqi),
          const SizedBox(height: 16),
          Row(
            children: [
              _Pollutant('PM2,5', air.pm25),
              _Pollutant('PM10', air.pm10),
              _Pollutant('NO₂', air.no2),
              _Pollutant('O₃', air.ozone),
            ],
          ),
          const SizedBox(height: 4),
          Text('µg/m³ · indice europeo EAQI', style: text.labelSmall),
          // fuori dall'Europa i pollini non ci sono proprio: niente riga
          if (pollen != null) ...[
            const SizedBox(height: 12),
            Divider(height: 1, color: p.text.withValues(alpha: 0.2)),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(Icons.local_florist_outlined, size: 20, color: p.text),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    pollen.isEmpty
                        ? 'Pollini: nessuno nell\'aria'
                        : 'Pollini: ${[for (final (name, l) in pollen) '$name ${l.label}'].join(', ')}',
                    style: text.bodyMedium,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// La scala dei sei livelli con un pallino sul valore di adesso. Il fondo
/// scala è 120: oltre 100 è tutto "pessima", basta un pezzetto.
class _Scale extends StatelessWidget {
  const _Scale({required this.aqi});

  final int aqi;

  static const _max = 120.0;

  @override
  Widget build(BuildContext context) {
    final p = context.style.palette;
    const levels = AqiLevel.values;
    return SizedBox(
      height: 14,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final x = (aqi / _max).clamp(0.0, 1.0) * w;
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.centerLeft,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Row(
                  children: [
                    for (final l in levels)
                      Expanded(
                        // l'ultimo livello è da 100 a 120: metà degli altri
                        flex: l == AqiLevel.extremelyPoor ? 1 : 2,
                        child: Container(
                          height: 6,
                          margin: EdgeInsets.only(
                            right: l == levels.last ? 0 : 2,
                          ),
                          color: l.color.withValues(alpha: 0.9),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(
                left: x - 7,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: AqiLevel.of(aqi).color,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.text, width: 2.5),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Pollutant extends StatelessWidget {
  const _Pollutant(this.name, this.value);

  final String name;
  final double? value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value == null ? '–' : '${value!.round()}',
            style: text.titleMedium,
          ),
          Text(name, style: text.labelMedium),
        ],
      ),
    );
  }
}
