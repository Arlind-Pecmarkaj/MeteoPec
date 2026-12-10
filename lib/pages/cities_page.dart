import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/city.dart';
import '../state/weather_controller.dart';
import '../theme/app_style.dart';
import '../utils/format.dart';
import '../utils/layout.dart';
import '../utils/spring.dart';
import '../widgets/glass_panel.dart';
import '../widgets/location_error.dart';

/// Le città preferite, ognuna con il meteo attuale.
/// Tocco: si apre nella Home. Scorrimento verso sinistra: si toglie, con la
/// possibilità di annullare. Le città si aggiungono dalla barra di ricerca.
class CitiesPage extends StatelessWidget {
  const CitiesPage({super.key, required this.padding, required this.onOpen});

  final EdgeInsets padding;

  /// chiamata dopo aver selezionato una città, per passare alla Home
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WeatherController>();
    final text = Theme.of(context).textTheme;
    final cities = controller.cities;
    final layout = Layout.of(context);

    Widget tile(int i) => Dismissible(
      key: ValueKey(cities[i].id),
      direction: DismissDirection.endToStart,
      background: _DeleteBackground(),
      onDismissed: (_) => _remove(context, controller, cities[i], i),
      child: _CityTile(
        city: cities[i],
        selected: cities[i] == controller.selected,
        onTap: () {
          controller.select(cities[i]);
          onOpen();
        },
      ),
    );

    final here = controller.here;
    final tiles = [
      // la posizione GPS sta sempre in cima e non si toglie
      if (here != null)
        _CityTile(
          city: here,
          selected: here == controller.selected,
          onTap: () {
            controller.select(here);
            onOpen();
          },
        )
      else if (controller.location != null)
        _UseHereTile(
          locating: controller.locating,
          onTap: () async {
            await showLocationError(
              context,
              controller.useHere(),
              bottom: padding.bottom - 12,
            );
            if (controller.here != null) onOpen();
          },
        ),
      for (var i = 0; i < cities.length; i++) tile(i),
    ];

    return RefreshIndicator(
      onRefresh: controller.refreshAll,
      edgeOffset: padding.top,
      color: context.style.palette.accent,
      child: ListView(
        padding: layout.wide ? padding : layout.center(padding),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 12),
          Text('Le tue città', style: text.titleLarge),
          const SizedBox(height: 4),
          Text(
            cities.isEmpty
                ? 'Non segui ancora nessuna città: cercane una nella barra in alto.'
                : 'Tocca per aprire, scorri a sinistra per togliere.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 16),
          // in orizzontale le città stanno in due colonne
          if (layout.wide)
            LayoutBuilder(
              builder: (context, box) {
                final w = (box.maxWidth - Layout.columnGap) / 2;
                return Wrap(
                  spacing: Layout.columnGap,
                  runSpacing: 12,
                  children: [
                    for (final t in tiles) SizedBox(width: w, child: t),
                  ],
                );
              },
            )
          else
            for (final t in tiles) ...[t, const SizedBox(height: 12)],
        ],
      ),
    );
  }

  void _remove(
    BuildContext context,
    WeatherController controller,
    City city,
    int index,
  ) {
    controller.remove(city);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('${city.name} tolta dalle tue città'),
        behavior: SnackBarBehavior.floating,
        // sopra la barra di navigazione
        margin: EdgeInsets.fromLTRB(16, 0, 16, padding.bottom - 12),
        action: SnackBarAction(
          label: 'Annulla',
          onPressed: () => controller.restore(city, index),
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.centerRight,
    padding: const EdgeInsets.only(right: 28),
    decoration: BoxDecoration(
      color: const Color(0xCCE5484D),
      borderRadius: BorderRadius.circular(24),
    ),
    child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
  );
}

/// Al posto della posizione finché non c'è: chiede il permesso e la cerca.
class _UseHereTile extends StatelessWidget {
  const _UseHereTile({required this.locating, required this.onTap});

  final bool locating;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;
    return Pressable(
      scale: 0.97,
      onTap: locating ? null : onTap,
      child: GlassPanel(
        radius: 24,
        child: Row(
          children: [
            Icon(Icons.near_me_rounded, size: 32, color: p.accent),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Usa la tua posizione', style: text.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    locating
                        ? 'Ricerca della posizione…'
                        : 'Il meteo di dove ti trovi, sempre in cima',
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
            if (locating)
              SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.accent,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CityTile extends StatelessWidget {
  const _CityTile({
    required this.city,
    required this.selected,
    required this.onTap,
  });

  final City city;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<WeatherController>();
    final state = controller.weatherOf(city);
    final w = state.weather;
    final text = Theme.of(context).textTheme;
    final p = context.style.palette;

    final IconData icon;
    final String condition;
    if (w != null) {
      icon = w.current.code.icon(isDay: w.current.isDay);
      condition = w.current.code.description;
    } else {
      icon = Icons.cloud_queue_rounded;
      condition = state.error ?? 'Caricamento…';
    }

    return Pressable(
      scale: 0.97,
      onTap: onTap,
      child: GlassPanel(
        radius: 24,
        child: Row(
          children: [
            Icon(
              icon,
              size: 32,
              color: w != null && w.current.code.isSunny && w.current.isDay
                  ? p.accent
                  : p.text,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          city.name,
                          style: text.titleMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      // la posizione GPS ha sempre la sua freccia, colorata
                      // se è quella aperta nella Home
                      if (city.isHere || selected) ...[
                        const SizedBox(width: 6),
                        Icon(
                          city.isHere
                              ? Icons.near_me_rounded
                              : Icons.location_on_rounded,
                          size: 16,
                          color: selected ? p.accent : p.text,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    condition,
                    style: text.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (w != null)
                    Text(
                      'Max ${formatTemp(w.today.max, fahrenheit: controller.fahrenheit)}'
                      '  Min ${formatTemp(w.today.min, fahrenheit: controller.fahrenheit)}',
                      style: text.labelMedium,
                    ),
                ],
              ),
            ),
            if (w != null)
              Text(
                formatTemp(
                  w.current.temperature,
                  fahrenheit: controller.fahrenheit,
                ),
                style: text.titleLarge?.copyWith(
                  fontWeight: FontWeight.w300,
                  fontSize: 36,
                ),
              )
            else if (state.loading)
              SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: p.accent,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
