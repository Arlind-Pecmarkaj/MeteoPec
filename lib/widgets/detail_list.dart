import 'package:flutter/material.dart';

import '../theme/app_style.dart';
import 'glass_panel.dart';

/// Una riga dei dettagli: "Vento · brezza leggera ..... 12 km/h".
class DetailItem {
  const DetailItem({
    required this.icon,
    required this.label,
    required this.value,
    this.note,
    this.accent = false,
  });

  final IconData icon;
  final String label;
  final String value;

  /// due parole che dicono se il valore è tanto o poco
  final String? note;

  /// icona arancio (UV alto, alba)
  final bool accent;
}

/// Dettagli in un pannello solo, una riga per voce: più compatto delle
/// schede quadrate, e si legge come una lista.
class DetailList extends StatelessWidget {
  const DetailList({super.key, required this.items, this.title});

  final List<DetailItem> items;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: text.labelMedium),
            const SizedBox(height: 4),
          ],
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Divider(height: 1, color: p.text.withValues(alpha: 0.2)),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 11),
              child: Row(
                children: [
                  Icon(
                    items[i].icon,
                    size: 20,
                    color: items[i].accent ? p.accent : p.text,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(items[i].label, style: text.bodyLarge),
                        if (items[i].note != null)
                          Text(items[i].note!, style: text.labelMedium),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(items[i].value, style: text.titleMedium),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
