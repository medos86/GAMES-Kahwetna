part of '../ludo_screen.dart';

/// Durée de la galipette d'arrivée d'un joueur (#2171).
const Duration kLudoFinishBurstDuration = Duration(milliseconds: 1200);

/// Nombre d'éclats autour du bouton d'arrivée (#2171).
const int kLudoBurstParticleCount = 12;

/// Couleurs qui viennent d'arriver : présentes dans [after] et absentes de [before], dans l'ordre d'arrivée (#2171).
List<LudoColor> ludoNewlyFinished(
  List<LudoColor> before,
  List<LudoColor> after,
) =>
    [
      for (final color in after)
        if (!before.contains(color)) color,
    ];

/// Angles des éclats, régulièrement répartis (pas d'aléatoire : résultat stable et testable) (#2171).
List<double> ludoBurstAngles(int count) => [
      for (var i = 0; i < count; i++) 2 * math.pi * i / count,
    ];

/// Affiche une galipette dans la couleur de chaque joueur qui vient d'arriver (#2171).
/// Les joueurs déjà arrivés au chargement ne rejouent pas l'animation.
class _FinishBursts extends StatefulWidget {
  const _FinishBursts({required this.rankings, required this.unit});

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
    if (!mounted) return;
    setState(() => _playing.remove(color));
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.unit;
    final size = 3 * u;
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final color in _playing)
            Positioned(
              key: ValueKey('finish-burst-${color.name}'),
              left: ludoGoalSlot(color).x * u - size / 2,
              top: ludoGoalSlot(color).y * u - size / 2,
              width: size,
              height: size,
              child: LudoFinishBurst(
                fill: _toneOf(color).fill,
                onDone: () => _done(color),
              ),
            ),
        ],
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
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: kLudoFinishBurstDuration,
  )
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    })
    ..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          painter: _FinishBurstPainter(
            progress: _controller.value,
            fill: widget.fill,
          ),
        ),
      );
}

class _FinishBurstPainter extends CustomPainter {
  _FinishBurstPainter({required this.progress, required this.fill});

  final double progress;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 3;
    final fade = (1 - progress).clamp(0.0, 1.0);

    // Bouton : apparaît vite avec un léger rebond, puis s'estompe.
    final pop = progress < 0.3
        ? Curves.elasticOut.transform(progress / 0.3)
        : 1.0;
    final discRadius = radius * 0.3 * pop;
    canvas.drawCircle(
      centre,
      discRadius,
      Paint()..color = fill.withValues(alpha: fade),
    );

    // Éclats : tournent et s'éloignent du centre, dans la couleur du joueur.
    final spread = radius * Curves.easeOut.transform(progress);
    final dotRadius = 1 + 3 * fade;
    final turn = 2 * math.pi * progress * 0.5;
    final dotPaint = Paint()..color = fill.withValues(alpha: fade);
    for (final angle in ludoBurstAngles(kLudoBurstParticleCount)) {
      final a = angle + turn;
      final dot = centre + Offset(math.cos(a), math.sin(a)) * spread;
      canvas.drawCircle(dot, dotRadius, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _FinishBurstPainter old) =>
      old.progress != progress || old.fill != fill;
}
