import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';
import '../../game/coinche.dart';

/// Cadre du plateau transformé en jauge : moitié gauche « Nous », moitié droite
/// « Eux », remplies du bas vers le haut ; en haut, l'objectif est atteint.
class CoincheFrameGauge extends StatelessWidget {
  const CoincheFrameGauge({super.key, required this.round, this.us = Team.ns});

  final RoundState round;

  /// Équipe du joueur local : la moitié gauche (#2360).
  final Team us;

  @override
  Widget build(BuildContext context) {
    final progress = roundProgress(round);
    if (progress == null) return const SizedBox.shrink();
    double ratio(Team team) {
      final p = progress[team]!;
      return p.goal <= 0 ? 1 : (p.points / p.goal).clamp(0.0, 1.0);
    }

    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 700);
    Widget side(Team team) => TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: ratio(team)),
          duration: duration,
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => CustomPaint(
            key: ValueKey('gauge:${team.name}'),
            painter: CoincheGaugePainter(ratio: value, left: team == us),
          ),
        );

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [for (final team in Team.values) side(team)],
      ),
    );
  }
}

/// Demi-cadre du bas-centre au haut-centre.
Path coincheGaugePath(Size size, {required bool left}) {
  const inset = 4.0;
  final radius = math.min(12.0, size.shortestSide / 4);
  final corner = Radius.circular(radius);
  final middle = size.width / 2;
  final edge = left ? inset : size.width - inset;
  final turn = left ? radius : -radius;
  final bottom = size.height - inset;
  return Path()
    ..moveTo(middle, bottom)
    ..lineTo(edge + turn, bottom)
    ..arcToPoint(Offset(edge, bottom - radius), radius: corner, clockwise: left)
    ..lineTo(edge, inset + radius)
    ..arcToPoint(Offset(edge + turn, inset), radius: corner, clockwise: left)
    ..lineTo(middle, inset);
}

class CoincheGaugePainter extends CustomPainter {
  const CoincheGaugePainter({required this.ratio, required this.left});

  final double ratio;
  final bool left;

  @override
  void paint(Canvas canvas, Size size) {
    final path = coincheGaugePath(size, left: left);
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = color;
    // Rail encre, visible même vide.
    canvas.drawPath(path, stroke(ComicPalette.halftone, 8));
    if (ratio <= 0) return;
    final metric = path.computeMetrics().first;
    final length = metric.length * ratio;
    final filled = metric.extractPath(0, length);
    final color = left ? ToastPalette.success : ComicPalette.red;
    canvas.drawPath(filled, stroke(ComicPalette.ink, 9));
    canvas.drawPath(filled, stroke(color, 6));
    // Perle lumineuse en tête de jauge.
    final head = metric.getTangentForOffset(length)!.position;
    canvas.drawCircle(head, 7, Paint()..color = ComicPalette.ink);
    canvas.drawCircle(head, 4.5, Paint()..color = ComicPalette.yellow);
  }

  @override
  bool shouldRepaint(CoincheGaugePainter old) =>
      old.ratio != ratio || old.left != left;
}
