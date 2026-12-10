import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../game/chkobba.dart';
import '../../../game/common.dart';
import '../chkobba_board_logic.dart';
import '../chkobba_card_face.dart';
import '../chkobba_shared_rows.dart';
import '../chkobba_table.dart';
import '../chkobba_table_layout.dart';
import 'online_chkobba_controller.dart';

/// Plateau de Chkobba en ligne (issue #1570).
///
/// Même tapis, mêmes mains et mêmes tailles de cartes que le solo : seuls
/// [ChkobbaTable], [ChkobbaHand] et les helpers de mise en page sont partagés.
/// Ne lit que [OnlineChkobbaController] (sans animation ni sauvegarde locale).
class OnlineChkobbaBoard extends StatelessWidget {
  const OnlineChkobbaBoard({super.key, required this.controller});

  final OnlineChkobbaController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final size = MediaQuery.sizeOf(context);
        final columns = size.width < 600 ? 4 : 6;
        // Mêmes proportions que le solo : dos adverse et main joueur.
        final cardHeight = math.min(math.max(size.height * 0.11, 56.0), 92.0);
        final playerHandHeight = chkobbaHandCardHeight(size.height);
        final tableHeight = (size.height * 0.4).clamp(220.0, 420.0);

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
            // Main de l'adversaire : dos uniquement, éventail retourné (comme le solo).
            ChkobbaHand(
              cards: opp,
              arc: true,
              mirror: true,
              width: cardHeight * 0.7 * 0.8,
              height: cardHeight * 0.8,
              builder: (_) => const ChkobbaCardBack(),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: tableHeight,
              child: ChkobbaTable(
                cards: _tableCells(columns),
                columns: columns,
              ),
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
              ChkobbaHand(
                cards: hand,
                arc: true,
                width: playerHandHeight * 0.7 * 1.15,
                height: playerHandHeight * 1.15,
                builder: (c) => ChkobbaCardFace(
                  key: ValueKey('online-hand-${c.id}'),
                  card: c,
                  onTap: myTurn ? () => controller.tapPlayerCard(c.id) : null,
                ),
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

  /// Emplacements du tapis : au moins 12, multiple du nombre de colonnes.
  /// Les emplacements viennent du contrôleur : une carte ne bouge pas quand une autre part.
  List<Widget?> _tableCells(int columns) {
    final game = controller.game;
    final assigned = controller.tableSlots();
    final used = assigned.values.fold<int>(
      0,
      (max, index) => math.max(max, index + 1),
    );
    final count = ((math.max(12, used) + columns - 1) ~/ columns) * columns;
    final cells = List<Widget?>.filled(count, null);
    for (final card in game.table) {
      cells[assigned[card.id]!] = ChkobbaCardFace(
        key: ValueKey('online-table-${card.id}'),
        card: card,
      );
    }
    return cells;
  }
}

/// Texte de fin de partie vu par ce joueur, ou null tant que la partie continue.
String? resultText(Player? winner) {
  if (winner == null) return null;
  return winner == Player.player ? 'Vous avez gagné !' : 'Vous avez perdu';
}
