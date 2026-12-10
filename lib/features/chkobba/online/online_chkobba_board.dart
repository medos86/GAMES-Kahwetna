import 'package:flutter/material.dart';

import '../../../game/chkobba.dart';
import '../../../game/common.dart';
import '../chkobba_board_logic.dart';
import '../chkobba_card_face.dart';
import 'online_chkobba_controller.dart';

/// Plateau de Chkobba en ligne (issue #1570).
///
/// Ne lit que [OnlineChkobbaController] : même logique que le solo (mixin
/// partagé), sans animation ni sauvegarde locale. Le plateau reste à jour
/// quand l'adversaire joue, grâce à l'écoute du contrôleur.
class OnlineChkobbaBoard extends StatelessWidget {
  const OnlineChkobbaBoard({super.key, required this.controller});

  final OnlineChkobbaController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final game = controller.game;
        final myTurn = game.turn == Player.player && game.winner == null;
        final hand = game.hands[Player.player] ?? const <ChkobbaCard>[];
        final opp = game.hands[Player.opponent] ?? const <ChkobbaCard>[];
        final pending = controller.pendingCapture;
        final me = game.scores[Player.player] ?? 0;
        final them = game.scores[Player.opponent] ?? 0;
        final scores = 'Moi $me  -  Adversaire $them';
        final result = resultText(game.winner);
        final linkText = controller.linkMessage ??
            (controller.reconnecting
                ? 'Connexion perdue, reprise en cours…'
                : null);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              scores,
              key: const ValueKey('online-scores'),
              textAlign: TextAlign.center,
            ),
            if (result != null)
              Text(
                result,
                key: const ValueKey('online-result'),
                textAlign: TextAlign.center,
              )
            else
              Text(
                myTurn ? 'À toi de jouer' : "Tour de l'adversaire",
                key: const ValueKey('online-turn'),
                textAlign: TextAlign.center,
              ),
            if (linkText != null)
              Text(
                linkText,
                key: const ValueKey('online-link'),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 12),
            _CardRow(
              keyPrefix: 'online-opp',
              cards: [for (final _ in opp) const ChkobbaCardBack()],
            ),
            const SizedBox(height: 12),
            _CardRow(
              keyPrefix: 'online-table',
              cards: [for (final c in game.table) ChkobbaCardFace(card: c)],
            ),
            const SizedBox(height: 12),
            if (pending != null)
              for (final option in pending.options)
                ElevatedButton(
                  key: ValueKey(
                    'online-capture-${option.map((c) => c.id).join('-')}',
                  ),
                  onPressed: () => controller.choosePendingCapture(option),
                  child: Text(option.map(chkobbaCardLabel).join(' + ')),
                )
            else
              _CardRow(
                keyPrefix: 'online-hand',
                cards: [
                  for (final c in hand)
                    ChkobbaCardFace(
                      key: ValueKey('online-hand-${c.id}'),
                      card: c,
                      onTap:
                          myTurn ? () => controller.tapPlayerCard(c.id) : null,
                    ),
                ],
              ),
            if (controller.feedback != null)
              Text(
                controller.feedback!,
                key: const ValueKey('online-feedback'),
                textAlign: TextAlign.center,
              ),
          ],
        );
      },
    );
  }
}

/// Largeur d'une carte sur le plateau en ligne ; la hauteur suit le ratio de la carte.
const double cardWidth = 56;

class _CardRow extends StatelessWidget {
  const _CardRow({required this.keyPrefix, required this.cards});

  final String keyPrefix;
  final List<Widget> cards;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < cards.length; i++)
          KeyedSubtree(
            key: ValueKey('$keyPrefix-$i'),
            // Largeur fixe : sans elle, AspectRatio prend toute la largeur (cartes géantes).
            child: SizedBox(width: cardWidth, child: cards[i]),
          ),
      ],
    );
  }
}

/// Texte de fin de partie vu par ce joueur, ou null tant que la partie continue.
String? resultText(Player? winner) {
  if (winner == null) return null;
  return winner == Player.player ? 'Vous avez gagné !' : 'Vous avez perdu';
}
