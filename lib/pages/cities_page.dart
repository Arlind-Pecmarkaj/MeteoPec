import 'package:flutter/material.dart';

import '../theme/app_style.dart';
import '../widgets/glass_panel.dart';

const _cities = [
  ('Roma', 'Sereno', 24, Icons.wb_sunny_rounded),
  ('Milano', 'Nuvoloso', 17, Icons.cloud_rounded),
  ('Napoli', 'Poco nuvoloso', 22, Icons.wb_cloudy_rounded),
  ('Torino', 'Pioggia leggera', 14, Icons.water_drop_rounded),
  ('Palermo', 'Sereno', 26, Icons.wb_sunny_rounded),
];

class CitiesPage extends StatelessWidget {
  const CitiesPage({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: padding,
      children: [
        const SizedBox(height: 12),
        Text('Le tue città', style: text.titleLarge),
        const SizedBox(height: 16),
        for (final (name, condition, temp, icon) in _cities) ...[
          GlassPanel(
            radius: 24,
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 32,
                  color: temp >= 24
                      ? context.style.palette.accent
                      : context.style.palette.text,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: text.titleMedium),
                      const SizedBox(height: 2),
                      Text(condition, style: text.bodyMedium),
                    ],
                  ),
                ),
                Text(
                  '$temp°',
                  style: text.titleLarge?.copyWith(
                    fontWeight: FontWeight.w300,
                    fontSize: 36,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
