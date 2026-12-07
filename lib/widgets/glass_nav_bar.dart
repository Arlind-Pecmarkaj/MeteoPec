import 'package:flutter/material.dart';

import '../theme/app_style.dart';
import 'glass_panel.dart';
import 'glass_rim.dart';

class NavItem {
  const NavItem(this.icon, this.label);
  final IconData icon;
  final String label;
}

/// Barra in basso con un selettore a pillola che scivola tra le voci.
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<NavItem> items;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final n = items.length;
    // allineamento orizzontale della pillola: da -1 (prima voce) a 1 (ultima)
    final x = n == 1 ? 0.0 : -1 + 2 * selected / (n - 1);

    return GlassPanel(
      radius: style.dims.navRadius,
      blur: style.dims.barBlur,
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        height: style.dims.navHeight,
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutBack,
              alignment: Alignment(x, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                heightFactor: 1,
                child: _Lens(
                  radius: style.dims.navPillRadius,
                  tint: style.palette.accent,
                  rim: style.palette.rimLight,
                  rimWidth: style.dims.rimWidth + 0.4,
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelected(i),
                      child: _Entry(item: items[i], active: i == selected),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Il selettore: una lente di vetro appena colorata d'arancio, non un
/// bottone pieno. Rende più vivi i colori che ci passano sotto.
class _Lens extends StatelessWidget {
  const _Lens({
    required this.radius,
    required this.tint,
    required this.rim,
    required this.rimWidth,
  });

  final double radius;
  final Color tint;
  final Color rim;
  final double rimWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: GlassRimPainter(
        radius: radius,
        color: rim,
        width: rimWidth,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: glassFilter(blur: 2, saturation: 1.3),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                // bianco con un filo d'arancio solo in basso: l'arancio
                // sopra l'azzurro darebbe un verde sporco
                colors: [
                  Colors.white.withValues(alpha: 0.42),
                  Color.lerp(Colors.white, tint, 0.5)!.withValues(alpha: 0.2),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.item, required this.active});

  final NavItem item;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final p = AppStyle.of(context).palette;
    final color = active ? p.text : p.textSoft;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(item.icon, color: color, size: 24),
        const SizedBox(height: 2),
        Text(
          item.label,
          style: TextStyle(
            color: color,
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
