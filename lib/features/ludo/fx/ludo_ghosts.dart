import 'package:material_ui/material_ui.dart';

import '../../../core/theme/comic_palette.dart';
import '../../../game/ludo.dart';
import '../ludo_layout.dart';

/// Arrivée (en unités de case) de chaque pion jouable (#2304).
List<({LudoColor color, double x, double y})> ludoLandings(
  LudoState game,
  Iterable<String> legalIds,
) {
  final dice = game.dice;
  if (dice == null) return const [];
  return [
    for (final token in game.tokens)
      if (legalIds.contains(token.id))
        _landing(token, token.progress == 0 ? 1 : token.progress + dice),
  ];
}

({LudoColor color, double x, double y}) _landing(Token token, int progress) {
  if (progress >= ludoFinish) {
    final slot = ludoGoalSlot(token.color);
    return (color: token.color, x: slot.x, y: slot.y);
  }
  final cell = cellOf(token.copyWith(progress: progress))!;
  return (color: token.color, x: cell.col + 0.5, y: cell.row + 0.5);
}

/// Anneaux fantômes aux cases d'arrivée.
class LudoGhosts extends StatelessWidget {
  const LudoGhosts({
    super.key,
    required this.game,
    required this.legalIds,
    required this.unit,
    required this.colors,
  });

  final LudoState game;
  final Iterable<String> legalIds;
  final double unit;
  final Map<LudoColor, Color> colors;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: Stack(
          children: [
            for (final (i, spot) in ludoLandings(game, legalIds).indexed)
              Positioned(
                key: ValueKey('ludo-ghost:$i'),
                left: (spot.x - 0.5) * unit,
                top: (spot.y - 0.5) * unit,
                width: unit,
                height: unit,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(game.rollId),
                  tween: Tween(begin: 0, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  builder: (context, v, _) => Transform.scale(
                    scale: 2 - v,
                    child: CustomPaint(
                      painter: _GhostPainter(colors[spot.color]!),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

class _GhostPainter extends CustomPainter {
  const _GhostPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide * 0.42;
    canvas.drawCircle(c, r, Paint()..color = color.withValues(alpha: 0.3));
    for (var i = 0; i < 8; i++) {
      final rect = Rect.fromCircle(center: c, radius: r);
      Paint arc(Color col, double width) => Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = width;
      canvas.drawArc(rect, i * 0.785, 0.45, false, arc(ComicPalette.ink, 4));
      canvas.drawArc(rect, i * 0.785, 0.45, false, arc(color, 2));
    }
  }

  @override
  bool shouldRepaint(_GhostPainter old) => old.color != color;
}
