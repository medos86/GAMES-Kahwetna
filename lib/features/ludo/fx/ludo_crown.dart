import 'package:material_ui/material_ui.dart';

import '../../../core/theme/comic_palette.dart';
import '../../../game/ludo.dart';
import 'ludo_frame_gauge.dart';

/// Couleur seule en tête (#2301), null au départ ou en cas d'égalité.
LudoColor? ludoLeader(LudoState game) {
  LudoColor? leader;
  var best = 0;
  for (final color in game.seats) {
    final cells = ludoColorCells(game, color);
    if (cells > best) {
      best = cells;
      leader = color;
    } else if (cells == best) {
      leader = null;
    }
  }
  return leader;
}

/// Pose une couronne BD sur l'avatar du meneur.
class LudoCrowned extends StatelessWidget {
  const LudoCrowned({super.key, required this.crowned, required this.child});

  final bool crowned;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          child,
          if (crowned)
            Positioned(
              top: -11,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (context, v, child) =>
                      Transform.scale(scale: v, child: child),
                  child: const CustomPaint(
                    key: ValueKey('ludo-crown'),
                    size: Size(24, 16),
                    painter: _CrownPainter(),
                  ),
                ),
              ),
            ),
        ],
      );
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(2, h)
      ..lineTo(0, 2)
      ..lineTo(w * 0.3, h * 0.55)
      ..lineTo(w / 2, 0)
      ..lineTo(w * 0.7, h * 0.55)
      ..lineTo(w, 2)
      ..lineTo(w - 2, h)
      ..close();
    canvas.drawPath(path, Paint()..color = ComicPalette.yellow);
    canvas.drawPath(
      path,
      Paint()
        ..color = ComicPalette.ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_CrownPainter old) => false;
}
