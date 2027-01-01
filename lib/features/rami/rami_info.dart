import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/rami.dart' as rules;
import '../../widgets/frame_gauge.dart';
import '../../widgets/game_info_plates.dart';

/// Marge avant le seuil qui termine la partie.
int ramiMargin(rules.RamiState game, int seat) =>
    math.max(0, game.targetScore - game.scores[seat]);

/// Adversaire le plus proche du seuil.
int ramiClosestOpponent(rules.RamiState game, int me) => [
      for (var seat = 0; seat < game.scores.length; seat++)
        if (seat != me) seat,
    ].reduce((a, b) => game.scores[b] > game.scores[a] ? b : a);

/// Plaques d'en-tête : ma marge, ma main en points, marge la plus faible adverse.
class RamiInfoPlates extends StatelessWidget {
  const RamiInfoPlates({
    super.key,
    required this.game,
    required this.me,
    required this.nameOf,
  });

  final rules.RamiState game;
  final int me;
  final String Function(int seat) nameOf;

  @override
  Widget build(BuildContext context) {
    final mine = '${ramiMargin(game, me)}';
    final hand = '${rules.handPointsOf(game.hands[me])}';
    final rival = ramiClosestOpponent(game, me);
    return GameInfoPlates(
      plates: [
        (label: t('infoMargin'), value: mine, color: ComicPalette.seatGreen),
        (label: t('infoHand'), value: hand, color: ComicPalette.ink),
        (
          label: nameOf(rival),
          value: '${ramiMargin(game, rival)}',
          color: ComicPalette.red,
        ),
      ],
      onTap: () => showGameInfo(context, [
        (t('infoGoal'), '${game.targetScore}'),
        (t('infoMargin'), mine),
        (t('infoHand'), hand),
        (t('infoStock'), '${game.stock.length}'),
        for (var seat = 0; seat < game.hands.length; seat++)
          if (seat != me)
            (
              nameOf(seat),
              tf('infoSeat', {
                'score': '${game.scores[seat]}',
                'cards': '${game.hands[seat].length}',
              }),
            ),
      ]),
    );
  }
}

/// Cadre du tapis en jauge des pénalités : moi à gauche, à droite l'adversaire
/// le plus proche du seuil.
class RamiFrameGauge extends StatelessWidget {
  const RamiFrameGauge({super.key, required this.game, required this.me});

  final rules.RamiState game;
  final int me;

  @override
  Widget build(BuildContext context) {
    double ratio(int seat) =>
        game.targetScore <= 0 ? 0 : game.scores[seat] / game.targetScore;
    Widget side(String name, double value, bool left, Color color) =>
        FrameGaugeSide(
          paintKey: ValueKey('gauge:$name'),
          ratio: value,
          left: left,
          color: color,
          inset: 3,
          corners: 19,
        );
    final mine = ratio(me);
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Orange quand je m'approche du seuil.
          side(
            'me',
            mine,
            true,
            mine >= 0.75 ? ComicPalette.orange : ToastPalette.success,
          ),
          side(
            'rival',
            ratio(ramiClosestOpponent(game, me)),
            false,
            ComicPalette.red,
          ),
        ],
      ),
    );
  }
}
