import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/common.dart';
import '../../game/domino.dart';
import '../../widgets/frame_gauge.dart';
import '../../widgets/game_info_plates.dart';

/// Points qui manquent à [player] pour gagner la partie.
int dominoPointsLeft(DominoState game, Player player) =>
    math.max(0, game.targetScore - game.scores[player]!);

/// Points des pierres de ma main (ce que l'adversaire peut encaisser).
int dominoMyPips(DominoState game) => game.hands[Player.player]!
    .fold(0, (sum, tile) => sum + tile.a + tile.b);

/// Plaques d'en-tête : reste pour moi, ma main, reste pour l'adversaire.
class DominoInfoPlates extends StatelessWidget {
  const DominoInfoPlates({super.key, required this.game});

  final DominoState game;

  @override
  Widget build(BuildContext context) {
    final mine = '${dominoPointsLeft(game, Player.player)}';
    final theirs = '${dominoPointsLeft(game, Player.opponent)}';
    final pips = '${dominoMyPips(game)}';
    return GameInfoPlates(
      plates: [
        (label: t('infoLeft'), value: mine, color: ComicPalette.seatGreen),
        (label: t('infoHand'), value: pips, color: ComicPalette.ink),
        (label: t('opponentShort'), value: theirs, color: ComicPalette.red),
      ],
      onTap: () => showGameInfo(context, [
        (t('infoGoal'), '${game.targetScore}'),
        (t('infoLeft'), mine),
        (t('infoOppLeft'), theirs),
        (t('infoHand'), pips),
        (t('infoOppTiles'), '${game.hands[Player.opponent]!.length}'),
        (t('infoStock'), '${game.boneyard.length}'),
      ]),
    );
  }
}

/// Cadre du tapis en jauge : moi à gauche, l'adversaire à droite.
class DominoFrameGauge extends StatelessWidget {
  const DominoFrameGauge({super.key, required this.game});

  final DominoState game;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final player in Player.values)
            FrameGaugeSide(
              paintKey: ValueKey('gauge:${player.name}'),
              ratio: game.targetScore <= 0
                  ? 0
                  : game.scores[player]! / game.targetScore,
              left: player == Player.player,
              color: player == Player.player
                  ? ToastPalette.success
                  : ComicPalette.red,
              corners: 18,
            ),
        ],
      ),
    );
  }
}
