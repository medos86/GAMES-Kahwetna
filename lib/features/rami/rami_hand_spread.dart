import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Une carte de la main : sa place cible (coin haut-gauche), son angle d'éventail et son contenu.
class RamiHandSlot {
  const RamiHandSlot({
    required this.id,
    required this.left,
    required this.top,
    required this.angle,
    required this.child,
  });

  final String id;
  final double left;
  final double top;

  /// Angle d'éventail appliqué à [child] (autour de son bas).
  final double angle;
  final Widget child;
}

/// Décalage restant d'une carte par rapport à sa place cible.
class _Offset {
  const _Offset(this.dx, this.dy, this.da);

  final double dx;
  final double dy;
  final double da;

  static const zero = _Offset(0, 0, 0);
}

/// Main animée sans relayout (#1623).
///
/// Chaque carte est placée directement à sa cible (un seul relayout quand la cible change).
/// L'animation ne fait que peindre le décalage restant, qui se résorbe vers zéro : un seul
/// contrôleur pour toute la main, au lieu d'un `AnimatedPositioned` par carte.
class RamiHandSpread extends StatefulWidget {
  const RamiHandSpread({
    super.key,
    required this.slots,
    required this.duration,
    this.curve = Curves.easeOut,
    this.hop = 0,
  });

  /// Cartes dans l'ordre de dessin (la dernière est au-dessus).
  final List<RamiHandSlot> slots;
  final Duration duration;
  final Curve curve;

  /// Hauteur du saut d'une carte qui parcourt plus de deux fois cette distance (#2209).
  final double hop;

  @override
  State<RamiHandSpread> createState() => _RamiHandSpreadState();
}

class _RamiHandSpreadState extends State<RamiHandSpread>
    with SingleTickerProviderStateMixin {
  static const double _epsilon = 0.01;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1,
  );

  /// Cibles de la mise en page précédente.
  Map<String, RamiHandSlot> _targets = {};

  /// Décalage restant de chaque carte à l'instant de la dernière cible.
  Map<String, _Offset> _from = {};

  @override
  void initState() {
    super.initState();
    // Sans cela, la première mise à jour ne voit pas les cartes déjà posées et saute.
    _targets = {for (final slot in widget.slots) slot.id: slot};
  }

  @override
  void didUpdateWidget(RamiHandSpread oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Facteur encore à résorber dans le trajet en cours (1 au départ, 0 à l'arrivée).
    final remaining = 1 - widget.curve.transform(_controller.value);
    final next = <String, _Offset>{};
    var moving = false;
    for (final slot in widget.slots) {
      var dx = 0.0;
      var dy = 0.0;
      var da = 0.0;
      final previous = _targets[slot.id];
      if (previous != null) {
        // Position affichée maintenant : ancienne cible + décalage restant.
        final shown = _from[slot.id] ?? _Offset.zero;
        dx = previous.left + shown.dx * remaining - slot.left;
        dy = previous.top + shown.dy * remaining - slot.top;
        da = previous.angle + shown.da * remaining - slot.angle;
      }
      if (dx.abs() > _epsilon || dy.abs() > _epsilon || da.abs() > _epsilon) {
        moving = true;
      }
      next[slot.id] = _Offset(dx, dy, da);
    }
    _from = next;
    _targets = {for (final slot in widget.slots) slot.id: slot};
    if (moving) {
      _controller.forward(from: 0);
    } else if (_controller.value != 1) {
      _controller.value = 1;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final slot in widget.slots)
          Positioned(
            key: ValueKey('pos:${slot.id}'),
            left: slot.left,
            top: slot.top,
            child: AnimatedBuilder(
              animation: _controller,
              child: slot.child,
              builder: (context, child) {
                final from = _from[slot.id] ?? _Offset.zero;
                final remaining = 1 - widget.curve.transform(_controller.value);
                final far = Offset(from.dx, from.dy).distance > widget.hop * 2;
                final jump = far
                    ? widget.hop * math.sin(math.pi * _controller.value)
                    : 0.0;
                return Transform.translate(
                  offset: Offset(
                    from.dx * remaining,
                    from.dy * remaining - jump,
                  ),
                  child: Transform.rotate(
                    angle: from.da * remaining,
                    alignment: Alignment.bottomCenter,
                    child: child,
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
