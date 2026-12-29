import 'package:material_ui/material_ui.dart';

import '../../../core/theme/comic_palette.dart';
import '../../../game/ludo.dart';
import '../ludo_layout.dart';

/// Vrai si un adversaire peut capturer [token] au prochain lancer (#2305).
bool ludoInDanger(LudoState game, Token token) {
  final index = trackIndex(token.color, token.progress);
  if (index == null || ludoSafeIndexes.contains(index)) return false;
  return game.tokens.any((other) {
    if (other.color == token.color) return false;
    final from = trackIndex(other.color, other.progress);
    if (from == null) return false;
    final distance = (index - from + ludoTrackLength) % ludoTrackLength;
    // Au-delà de la case 51, l'adversaire rentre chez lui et ne capture plus.
    return distance >= 1 && distance <= 6 && other.progress + distance <= 51;
  });
}

/// Triangle d'alerte au-dessus des pions menacés des joueurs [watched].
class LudoDanger extends StatelessWidget {
  const LudoDanger({
    super.key,
    required this.game,
    required this.watched,
    required this.unit,
  });

  final LudoState game;
  final Iterable<LudoColor> watched;
  final double unit;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final placed in layoutTokens(game.tokens))
              if (watched.contains(placed.token.color) &&
                  ludoInDanger(game, placed.token))
                Positioned(
                  key: ValueKey('ludo-danger:${placed.token.id}'),
                  left: placed.x * unit,
                  top: (placed.y - 0.95) * unit,
                  width: 0.62 * unit,
                  height: 0.55 * unit,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 1500),
                    builder: (context, v, child) => Transform.scale(
                      // Trois battements, puis fixe.
                      scale: 1 +
                          0.35 *
                              (v * 3 * 3.14159).remainder(3.14159) /
                              3.14159 *
                              (1 - v),
                      child: child,
                    ),
                    child: const CustomPaint(painter: _WarnPainter()),
                  ),
                ),
          ],
        ),
      );
}

class _WarnPainter extends CustomPainter {
  const _WarnPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(path, Paint()..color = ComicPalette.yellow);
    canvas.drawPath(
      path,
      Paint()
        ..color = ComicPalette.ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 1.5,
    );
    final mark = Paint()
      ..color = ComicPalette.ink
      ..strokeCap = StrokeCap.round
      ..strokeWidth = w * 0.13;
    canvas.drawLine(Offset(w / 2, h * 0.35), Offset(w / 2, h * 0.62), mark);
    canvas.drawCircle(Offset(w / 2, h * 0.82), w * 0.07, mark);
  }

  @override
  bool shouldRepaint(_WarnPainter old) => false;
}
