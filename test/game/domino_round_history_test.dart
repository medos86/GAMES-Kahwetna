// Historique des manches Domino (#1781) : chaque manche terminée ajoute les points
// de chaque joueur, et l'historique survit au JSON.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

DominoState _blockedRound() => DominoState(
      hands: {
        Player.player: const [],
        Player.opponent: const [DominoTile(id: 'o-3-4', a: 3, b: 4)],
      },
      boneyard: const [],
      chain: const [PlacedTile(id: 'c-1-1', a: 1, b: 1, left: 1, right: 1)],
      leftEnd: 1,
      rightEnd: 1,
      scores: const {Player.player: 0, Player.opponent: 0},
      turn: Player.opponent,
      consecutivePasses: 1,
      roundWinner: null,
      matchWinner: null,
      pointsAwarded: 0,
      targetScore: 100,
      round: 1,
    );

void main() {
  group('Domino : historique des manches (#1781)', () {
    test('une manche bloquée ajoute les points du gagnant', () {
      final ended = passDomino(_blockedRound(), Player.opponent);

      expect(ended.roundWinner, Player.player);
      expect(ended.roundHistory, [
        {Player.player: 7, Player.opponent: 0},
      ]);
    });

    test('l\'historique est repris à la manche suivante et survit au JSON', () {
      final ended = passDomino(_blockedRound(), Player.opponent);
      final next = newDominoRound(
        targetScore: 100,
        scores: ended.scores,
        round: 2,
        roundHistory: ended.roundHistory,
        random: () => 0.0,
      );
      expect(next.roundHistory, ended.roundHistory);

      final restored = DominoState.fromJson(next.toJson());
      expect(restored.roundHistory, ended.roundHistory);
    });

    test('une partie neuve a un historique vide', () {
      final fresh = newDominoRound(
        targetScore: 100,
        random: () => 0.0,
      );
      expect(fresh.roundHistory, isEmpty);
    });
  });
}
