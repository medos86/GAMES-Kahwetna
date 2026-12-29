import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/comic_palette.dart';
import '../../../core/theme/ludo_iguana_colors.dart';
import '../../../game/ludo.dart';

/// Marge réservée autour du plateau pour le cadre-jauge (#2298).
const ludoGaugeMargin = 9.0;

/// Cases parcourues par les 4 pions d'une couleur.
int ludoColorCells(LudoState game, LudoColor color) => game.tokens
    .where((k) => k.color == color)
    .fold(0, (sum, k) => sum + k.progress);

/// Avancée d'une couleur, de 0 à 1.
double ludoColorProgress(LudoState game, LudoColor color) =>
    ludoColorCells(game, color) / (4 * ludoFinish);

/// Nombre d'ampoules par couleur sur le cadre.
const ludoBulbsPerColor = 14;

/// Ampoules allumées pour une avancée de 0 à 1 : au moins une dès le premier pas,
/// toutes seulement à la fin.
int ludoLitBulbs(double ratio) {
  if (ratio <= 0) return 0;
  if (ratio >= 1) return ludoBulbsPerColor;
  return (ratio * ludoBulbsPerColor).ceil().clamp(1, ludoBulbsPerColor - 1);
}

/// Quart de cadre du côté de la maison de [color], dans le sens horaire :
/// rouge en haut à gauche, puis vert, jaune et bleu.
Path ludoGaugePath(Size size, LudoColor color) {
  const inset = 4.0;
  final r = math.min(16.0, size.shortestSide / 4);
  final w = size.width;
  final h = size.height;
  final (start, corner, end) = switch (color) {
    LudoColor.red => (
        Offset(inset, h / 2),
        const Offset(inset, inset),
        Offset(w / 2, inset),
      ),
    LudoColor.green => (
        Offset(w / 2, inset),
        Offset(w - inset, inset),
        Offset(w - inset, h / 2),
      ),
    LudoColor.yellow => (
        Offset(w - inset, h / 2),
        Offset(w - inset, h - inset),
        Offset(w / 2, h - inset),
      ),
    LudoColor.blue => (
        Offset(w / 2, h - inset),
        Offset(inset, h - inset),
        Offset(inset, h / 2),
      ),
  };
  Offset toward(Offset to) =>
      corner + (to - corner) / (to - corner).distance * r;
  final a = toward(start);
  final b = toward(end);
  return Path()
    ..moveTo(start.dx, start.dy)
    ..lineTo(a.dx, a.dy)
    ..arcToPoint(b, radius: Radius.circular(r))
    ..lineTo(end.dx, end.dy);
}

/// Cadre d'ampoules : jauge d'avancée à 4 couleurs, sans clignotement.
class LudoFrameGauge extends StatelessWidget {
  const LudoFrameGauge({super.key, required this.game, required this.colors});

  final LudoState game;
  final Map<LudoColor, Color> colors;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 900);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final color in game.seats)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: ludoColorProgress(game, color)),
              duration: duration,
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => CustomPaint(
                key: ValueKey('ludo-gauge:${color.name}'),
                painter: LudoGaugePainter(
                  ratio: value,
                  color: color,
                  fill: colors[color]!,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class LudoGaugePainter extends CustomPainter {
  const LudoGaugePainter({
    required this.ratio,
    required this.color,
    required this.fill,
  });

  final double ratio;
  final LudoColor color;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final metric = ludoGaugePath(size, color).computeMetrics().first;
    final lit = ludoLitBulbs(ratio);
    for (var i = 0; i < ludoBulbsPerColor; i++) {
      final at = metric
          .getTangentForOffset(metric.length * (i + 0.5) / ludoBulbsPerColor)!
          .position;
      final on = i < lit;
      // Seule la dernière ampoule allumée a un halo : le cadre reste calme.
      if (i == lit - 1) {
        canvas.drawCircle(
          at,
          6.5,
          Paint()..color = ComicPalette.yellow.withValues(alpha: 0.55),
        );
      }
      canvas.drawCircle(at, 4.5, Paint()..color = ComicPalette.ink);
      canvas.drawCircle(
        at,
        3.2,
        Paint()..color = on ? fill : ComicPalette.halftone,
      );
      if (on) {
        canvas.drawCircle(
          at + const Offset(-1, -1),
          1,
          Paint()..color = ludoBulbGlintColor,
        );
      }
    }
  }

  @override
  bool shouldRepaint(LudoGaugePainter old) =>
      old.ratio != ratio || old.fill != fill;
}
