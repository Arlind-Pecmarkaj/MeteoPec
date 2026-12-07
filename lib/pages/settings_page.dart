import 'package:flutter/material.dart';

import '../theme/app_style.dart';
import '../theme/theme_controller.dart';
import '../widgets/glass_panel.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.padding});

  final EdgeInsets padding;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  // per ora gli interruttori non salvano niente, tranne il tema scuro che
  // cambia subito l'aspetto dell'app
  bool _fahrenheit = false;
  bool _rain = true;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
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
                value: _fahrenheit,
                onChanged: (v) => setState(() => _fahrenheit = v),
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
        GlassPanel(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Row(
            children: [
              Text('Informazioni', style: text.titleMedium),
              const Spacer(),
              Text('MeteoPec 0.1', style: text.bodyMedium),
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
