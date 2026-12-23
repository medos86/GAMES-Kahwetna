part of '../ludo_screen.dart';

/// Durée de la galipette d'arrivée d'un joueur (#2171).
const Duration kLudoFinishBurstDuration = Duration(milliseconds: 1200);

/// Nombre d'éclats autour du bouton d'arrivée (#2171).
const int kLudoBurstParticleCount = 12;

/// Couleurs qui viennent d'arriver, dans l'ordre d'arrivée (#2171).
List<LudoColor> ludoNewlyFinished(
  List<LudoColor> before,
  List<LudoColor> after,
) {
  final fresh = <LudoColor>[];
  for (final color in after) {
    if (!before.contains(color)) {
      fresh.add(color);
    }
  }
  return fresh;
}

/// Angles des éclats, régulièrement répartis (pas d'aléatoire, résultat stable) (#2171).
List<double> ludoBurstAngles(int count) {
  final angles = <double>[];
  for (var i = 0; i < count; i++) {
    angles.add(2 * math.pi * i / count);
  }
  return angles;
}

/// Affiche une galipette dans la couleur de chaque joueur qui vient d'arriver (#2171).
/// Les joueurs déjà arrivés au chargement ne rejouent pas l'animation.
class _FinishBursts extends StatefulWidget {
  const _FinishBursts({
    required this.rankings,
    required this.unit,
  });

  final List<LudoColor> rankings;
  final double unit;

  @override
  State<_FinishBursts> createState() => _FinishBurstsState();
}

class _FinishBurstsState extends State<_FinishBursts> {
  late List<LudoColor> _seen = widget.rankings;
  final List<LudoColor> _playing = [];

  @override
  void didUpdateWidget(covariant _FinishBursts oldWidget) {
    super.didUpdateWidget(oldWidget);
    final fresh = ludoNewlyFinished(_seen, widget.rankings);
    _seen = widget.rankings;
    _playing.addAll(fresh);
  }

  void _done(LudoColor color) {
    if (!mounted) {
      return;
    }
    setState(() => _playing.remove(color));
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.unit;
    final size = 3 * u;
    final children = <Widget>[];
    for (final color in _playing) {
      final slot = ludoGoalSlot(color);
      children.add(
        Positioned(
          key: ValueKey('finish-burst-${color.name}'),
          left: slot.x * u - size / 2,
          top: slot.y * u - size / 2,
          width: size,
          height: size,
          child: LudoFinishBurst(
            fill: _toneOf(color).fill,
            onDone: () => _done(color),
          ),
        ),
      );
    }
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: children,
      ),
    );
  }
}

/// Galipette unique : un bouton qui apparaît dans la couleur du joueur, puis des éclats qui s'envolent (#2171).
class LudoFinishBurst extends StatefulWidget {
  const LudoFinishBurst({
    super.key,
    required this.fill,
    required this.onDone,
  });

  final Color fill;
  final VoidCallback onDone;

  @override
  State<LudoFinishBurst> createState() => _LudoFinishBurstState();
}

class _LudoFinishBurstState extends State<LudoFinishBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: kLudoFinishBurstDuration,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onDone();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => CustomPaint(
        painter: _FinishBurstPainter(
          progress: _controller.value,
          fill: widget.fill,
        ),
      ),
    );
  }
}

class _FinishBurstPainter extends CustomPainter {
  _FinishBurstPainter({
    required this.progress,
    required this.fill,
  });

  final double progress;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 3;
    final fade = (1 - progress).clamp(0.0, 1.0);

    // Bouton : apparaît vite avec un léger rebond, puis s'estompe.
    var pop = 1.0;
    if (progress < 0.3) {
      pop = Curves.elasticOut.transform(progress / 0.3);
    }
    final discPaint = Paint()..color = fill.withValues(alpha: fade);
    canvas.drawCircle(centre, radius * 0.3 * pop, discPaint);

    // Éclats : tournent et s'éloignent du centre, dans la couleur du joueur.
    final spread = radius * Curves.easeOut.transform(progress);
    final dotRadius = 1 + 3 * fade;
    final turn = math.pi * progress;
    final dotPaint = Paint()..color = fill.withValues(alpha: fade);
    for (final angle in ludoBurstAngles(kLudoBurstParticleCount)) {
      final a = angle + turn;
      final dot = centre + Offset(math.cos(a), math.sin(a)) * spread;
      canvas.drawCircle(dot, dotRadius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FinishBurstPainter old) {
    return old.progress != progress || old.fill != fill;
  }
}
