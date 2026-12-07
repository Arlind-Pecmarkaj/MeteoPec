import 'package:flutter/material.dart';

import '../theme/app_style.dart';
import '../widgets/edge_blur.dart';
import '../widgets/glass_panel.dart';

// Dati finti, giusto per vedere come viene la grafica.
const _hours = [
  ('Ora', Icons.wb_sunny_rounded, '24°'),
  ('15', Icons.wb_sunny_rounded, '25°'),
  ('16', Icons.wb_cloudy_rounded, '25°'),
  ('17', Icons.wb_cloudy_rounded, '23°'),
  ('18', Icons.cloud_rounded, '21°'),
  ('19', Icons.cloud_rounded, '19°'),
  ('20', Icons.nightlight_round, '18°'),
  ('21', Icons.nightlight_round, '17°'),
];

const _days = [
  ('Oggi', Icons.wb_sunny_rounded, 16, 27),
  ('Mar', Icons.wb_cloudy_rounded, 15, 24),
  ('Mer', Icons.water_drop_rounded, 14, 20),
  ('Gio', Icons.water_drop_rounded, 13, 19),
  ('Ven', Icons.cloud_rounded, 13, 21),
  ('Sab', Icons.wb_sunny_rounded, 14, 25),
  ('Dom', Icons.wb_sunny_rounded, 15, 26),
];

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: padding,
      children: [
        const SizedBox(height: 12),
        Center(child: Text('Roma', style: text.titleLarge)),
        const SizedBox(height: 6),
        Center(child: Text('24°', style: text.displayLarge)),
        const SizedBox(height: 6),
        Center(child: Text('Sereno', style: text.titleMedium)),
        const SizedBox(height: 2),
        Center(child: Text('Max 27°  Min 16°', style: text.bodyMedium)),
        const SizedBox(height: 28),
        _HourlyPanel(),
        const SizedBox(height: 14),
        _DailyPanel(),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(
              child: _DetailTile(
                icon: Icons.air_rounded,
                label: 'VENTO',
                value: '12 km/h',
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: _DetailTile(
                icon: Icons.water_drop_outlined,
                label: 'UMIDITÀ',
                value: '48%',
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Row(
          children: [
            Expanded(
              child: _DetailTile(
                icon: Icons.wb_sunny_outlined,
                label: 'INDICE UV',
                value: '6',
                accent: true,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: _DetailTile(
                icon: Icons.speed_rounded,
                label: 'PRESSIONE',
                value: '1016 hPa',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HourlyPanel extends StatefulWidget {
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
    return GlassPanel(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text('PROSSIME ORE', style: text.labelMedium),
          ),
          const SizedBox(height: 12),
          // la lista parte a 10 px dal bordo: cosÃ¬ la sfocatura non
          // sbava sul contorno scuro del vetro
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: SizedBox(
              height: 92,
              child: Stack(
                children: [
                  ListView.separated(
                    controller: _controller,
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    itemCount: _hours.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 22),
                    itemBuilder: (_, i) {
                      final (hour, icon, temp) = _hours[i];
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(hour, style: text.bodyMedium),
                          Icon(
                            icon,
                            color: i == 0
                                ? style.palette.accent
                                : style.palette.text,
                            size: 28,
                          ),
                          Text(temp, style: text.titleMedium),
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
        ],
      ),
    );
  }
}

class _DailyPanel extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('PROSSIMI 7 GIORNI', style: text.labelMedium),
          const SizedBox(height: 6),
          for (var i = 0; i < _days.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: context.style.palette.text.withValues(alpha: 0.25),
              ),
            _DayRow(
              day: _days[i].$1,
              icon: _days[i].$2,
              min: _days[i].$3,
              max: _days[i].$4,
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
    required this.icon,
    required this.min,
    required this.max,
  });

  final String day;
  final IconData icon;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(width: 56, child: Text(day, style: text.titleMedium)),
          Icon(icon, color: context.style.palette.text, size: 24),
          const Spacer(),
          Text(
            '$min°',
            style: text.bodyLarge?.copyWith(
              color: context.style.palette.text.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 14),
          Text('$max°', style: text.titleMedium),
        ],
      ),
    );
  }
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
              Text(label, style: text.labelMedium),
            ],
          ),
          const SizedBox(height: 14),
          Text(value, style: text.titleLarge?.copyWith(fontSize: 26)),
        ],
      ),
    );
  }
}
