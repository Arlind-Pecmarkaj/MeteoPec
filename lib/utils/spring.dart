import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Animazioni a molla. Una curva normale (easeOut…) dice dove essere a
/// ogni istante; una molla invece ha massa, rigidità e attrito, e si muove
/// come una cosa vera: parte veloce, rallenta, e se l'attrito è basso
/// supera di poco l'arrivo e ci torna. Se la si interrompe a metà riparte
/// dalla velocità che aveva, senza scatti.
///
/// La fisica è quella di Flutter (SpringSimulation); qui ci sono solo le
/// molle usate nell'app e due modi comodi di usarle.
abstract final class Springs {
  /// la pillola della barra in basso: rapida, rimbalza appena
  static final selector = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 380,
    ratio: 0.72,
  );

  /// i controlli premuti: secca, quasi senza rimbalzo
  static final press = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 600,
    ratio: 0.6,
  );

  /// il cambio di pagina: morbido, senza superare la pagina (si vedrebbe
  /// un pezzo di quella dopo)
  static final page = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 200,
    ratio: 1,
  );
}

/// Una molla da 0 a 1 usata come [Curve], per le API che vogliono una
/// curva e una durata (PageController.animateToPage, AnimatedContainer…).
/// La durata giusta è [settle]: il tempo che ci mette la molla a fermarsi.
class SpringCurve extends Curve {
  SpringCurve(this.spring)
    : _sim = SpringSimulation(spring, 0, 1, 0),
      settle = _settleTime(spring);

  final SpringDescription spring;
  final SpringSimulation _sim;

  /// quanto ci mette a fermarsi (entro mezzo millesimo dall'arrivo)
  final Duration settle;

  static Duration _settleTime(SpringDescription spring) {
    final sim = SpringSimulation(
      spring,
      0,
      1,
      0,
      tolerance: const Tolerance(distance: 5e-4, velocity: 5e-3),
    );
    var t = 0.0;
    while (!sim.isDone(t) && t < 3) {
      t += 1 / 120;
    }
    return Duration(microseconds: (t * 1e6).round());
  }

  @override
  double transformInternal(double t) => _sim.x(t * settle.inMicroseconds / 1e6);
}

/// Si rimpicciolisce un poco sotto il dito e torna su con una molla: il
/// segno che il tocco è arrivato. Non cambia cosa fa il tocco ([onTap]).
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// grandezza mentre è premuto
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  // senza limiti: la molla può superare 1 di poco, ed è il rimbalzo
  late final _c = AnimationController.unbounded(vsync: this, value: 1);

  void _to(double target) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.value = target;
      return;
    }
    _c.animateWith(
      SpringSimulation(Springs.press, _c.value, target, _c.velocity),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _to(widget.scale) : null,
      onTapUp: enabled ? (_) => _to(1) : null,
      onTapCancel: enabled ? () => _to(1) : null,
      onTap: widget.onTap,
      child: ScaleTransition(scale: _c, child: widget.child),
    );
  }
}
