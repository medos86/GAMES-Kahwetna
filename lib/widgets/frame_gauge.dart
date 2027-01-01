import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/theme/comic_palette.dart';

/// Moitié d'un cadre-jauge, remplie du bas vers le haut (Belote, Domino, Rami).
/// Superposée au plateau et passive : ne prend aucune place.
class FrameGaugeSide extends StatelessWidget {
  const FrameGaugeSide({
    super.key,
    required this.ratio,
    required this.left,
    required this.color,
    this.paintKey,
    this.inset = 4,
    this.corners = 12,
  });

  final double ratio;
  final bool left;
  final Color color;
  final Key? paintKey;
  final double inset;
  final double corners;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: ratio.clamp(0.0, 1.0)),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) => CustomPaint(
          key: paintKey,
          painter: FrameGaugePainter(
            ratio: left ? 0.7 : 0.4,
            left: left,
            color: color,
            inset: inset,
            corners: corners,
          ),
        ),
      ),
    );
  }
}

/// Demi-cadre du bas-centre au haut-centre.
Path frameGaugePath(
  Size size, {
  required bool left,
  double inset = 4,
  double corners = 12,
}) {
  final radius = math.min(corners, size.shortestSide / 4);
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

class FrameGaugePainter extends CustomPainter {
  const FrameGaugePainter({
    required this.ratio,
    required this.left,
    required this.color,
    this.inset = 4,
    this.corners = 12,
  });

  final double ratio;
  final bool left;
  final Color color;
  final double inset;
  final double corners;

  @override
  void paint(Canvas canvas, Size size) {
    final path = frameGaugePath(
      size,
      left: left,
      inset: inset,
      corners: corners,
    );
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
    canvas.drawPath(filled, stroke(ComicPalette.ink, 9));
    canvas.drawPath(filled, stroke(color, 6));
    // Perle lumineuse en tête de jauge.
    final head = metric.getTangentForOffset(length)!.position;
    canvas.drawCircle(head, 7, Paint()..color = ComicPalette.ink);
    canvas.drawCircle(head, 4.5, Paint()..color = ComicPalette.yellow);
  }

  @override
  bool shouldRepaint(FrameGaugePainter old) =>
      old.ratio != ratio ||
      old.left != left ||
      old.color != color ||
      old.inset != inset ||
      old.corners != corners;
}
