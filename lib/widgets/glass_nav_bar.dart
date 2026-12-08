import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/app_style.dart';
import 'glass_panel.dart';
import 'glass_rim.dart';
import '../utils/spring.dart';

class NavItem {
  const NavItem(this.icon, this.label);
  final IconData icon;
  final String label;
}

/// Barra in basso con un selettore a pillola che scivola tra le voci.
///
/// La pillola si muove con una molla ([Springs.selector]) e mentre corre
/// si allunga e si schiaccia un poco, come una goccia: più va veloce, più
/// si stira. Se si tocca un'altra voce a metà corsa riparte da dov'è, con
/// la velocità che ha.
class GlassNavBar extends StatefulWidget {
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
  State<GlassNavBar> createState() => _GlassNavBarState();
}

class _GlassNavBarState extends State<GlassNavBar>
    with SingleTickerProviderStateMixin {
  /// posizione della pillola in voci (0 = la prima): senza limiti, perché
  /// la molla supera l'arrivo di un poco prima di fermarsi
  late final _pos = AnimationController.unbounded(
    vsync: this,
    value: widget.selected.toDouble(),
  );

  @override
  void didUpdateWidget(GlassNavBar old) {
    super.didUpdateWidget(old);
    if (widget.selected == old.selected) return;
    final target = widget.selected.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pos.value = target;
    } else {
      _pos.animateWith(
        SpringSimulation(Springs.selector, _pos.value, target, _pos.velocity),
      );
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = AppStyle.of(context);
    final items = widget.items;
    final n = items.length;

    return GlassSurface(
      radius: style.dims.navRadius,
      bar: true,
      child: Padding(
        padding: const EdgeInsets.all(GlassNavBar.inset),
        child: SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              AnimatedBuilder(
                animation: _pos,
                // la lente non cambia: si costruisce una volta sola
                child: _Lens(
                  radius: style.dims.navPillRadius,
                  tint: style.palette.accent,
                  rim: style.palette.rimLight,
                  rimWidth: style.dims.rimWidth + 0.4,
                ),
                builder: (context, lens) {
                  // da -1 (prima voce) a 1 (ultima)
                  final x = n == 1 ? 0.0 : -1 + 2 * _pos.value / (n - 1);
                  // velocità in voci al secondo: a 10 la pillola è il 30%
                  // più larga e un po' più bassa
                  final stretch = (_pos.velocity.abs() * 0.03).clamp(0.0, 0.3);
                  return Align(
                    alignment: Alignment(x, 0),
                    child: FractionallySizedBox(
                      widthFactor: (1 + stretch) / n,
                      heightFactor: 1 - stretch * 0.25,
                      child: lens,
                    ),
                  );
                },
              ),
              Row(
                children: [
                  for (var i = 0; i < n; i++)
                    Expanded(
                      child: Pressable(
                        scale: 0.9,
                        onTap: () => widget.onSelected(i),
                        child: _Entry(
                          item: items[i],
                          active: i == widget.selected,
                          compact: widget.compact,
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
