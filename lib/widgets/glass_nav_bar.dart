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
    required this.height,
    this.compact = false,
  });

  final List<NavItem> items;
  final int selected;
  final ValueChanged<int> onSelected;

  /// altezza delle voci; la barra è più alta di 2 × [inset]
  final double height;

  /// in orizzontale: icona accanto al nome invece che sopra
  final bool compact;

  /// bordo tra la barra e le voci
  static const inset = 6.0;

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final n = items.length;
    // allineamento orizzontale della pillola: da -1 (prima voce) a 1 (ultima)
    final x = n == 1 ? 0.0 : -1 + 2 * selected / (n - 1);

    return GlassSurface(
      radius: style.dims.navRadius,
      bar: true,
      child: Padding(
        padding: const EdgeInsets.all(inset),
        child: SizedBox(
          height: height,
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
                        child: _Entry(
                          item: items[i],
                          active: i == selected,
                          compact: compact,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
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
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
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
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({
    required this.item,
    required this.active,
    required this.compact,
  });

  final NavItem item;
  final bool active;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = AppStyle.of(context).palette;
    final color = active ? p.text : p.textSoft;
    final icon = Icon(item.icon, color: color, size: compact ? 22 : 24);
    final label = Text(
      item.label,
      maxLines: 1,
      style: TextStyle(
        color: color,
        fontSize: compact ? 14 : 12,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
        shadows: p.textShadows,
      ),
    );
    // in orizzontale la barra è bassa e larga: icona e nome affiancati
    // Center: la riga prende l'altezza del contenuto e senza starebbe in
    // alto nella barra
    return compact
        ? Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [icon, const SizedBox(width: 8), label],
            ),
          )
        : Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [icon, const SizedBox(height: 2), label],
          );
  }
}
