// Issue #1860 (révisée) : le facile capture toujours quand une prise existe, avec la carte la plus faible.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Table : un 7 de deniers. Main de l'adversaire : un 7 (prise possible) et un 2.
ChkobbaState _capturableState() {
  final base = newMatch(targetScore: 11, random: () => 0.5);
  return base.copyWith(
    table: const [
      ChkobbaCard(suit: Suit.deniers, rank: 7, id: 'table-7'),
    ],
    hands: {
      Player.player: const [
        ChkobbaCard(suit: Suit.coupes, rank: 3, id: 'p-3'),
      ],
      Player.opponent: const [
        ChkobbaCard(suit: Suit.epees, rank: 7, id: 'o-7'),
        ChkobbaCard(suit: Suit.batons, rank: 2, id: 'o-2'),
      ],
    },
    deck: const [],
    turn: Player.opponent,
  );
}

void main() {
  group('Chkobba : niveau facile, capture obligatoire (#278)', () {
    test('une prise existe : le facile capture à tous les tirages', () {
      for (var i = 0; i <= 100; i++) {
        final move = chooseOpponentMove(
          _capturableState(),
          AiLevel.facile,
          random: () => i / 100,
        );
        expect(move.capture, isTrue, reason: 'tirage $i');
        expect(move.cardId, 'o-7');
      }
    });

    test('plusieurs prises : il choisit la carte qui rapporte le moins', () {
      // Table : 3 de coupes et 4 de batons. Le 7 de epees prend la paire 3+4,
      // le 4 de deniers prend le 4 de batons seul (valeur plus faible).
      final base = newMatch(targetScore: 11, random: () => 0.5);
      final state = base.copyWith(
        table: const [
          ChkobbaCard(suit: Suit.coupes, rank: 3, id: 'table-3'),
          ChkobbaCard(suit: Suit.batons, rank: 4, id: 'table-4'),
        ],
        hands: {
          Player.player: const [
            ChkobbaCard(suit: Suit.coupes, rank: 1, id: 'p-1'),
          ],
          Player.opponent: const [
            ChkobbaCard(suit: Suit.epees, rank: 7, id: 'o-7'),
            ChkobbaCard(suit: Suit.deniers, rank: 4, id: 'o-4'),
          ],
        },
        deck: const [],
        turn: Player.opponent,
      );
      final move = chooseOpponentMove(
        state,
        AiLevel.facile,
        random: () => 0.0,
      );
      expect(move.capture, isTrue);
      expect(move.cardId, 'o-4');
    });

    test('aucune prise : le facile défausse sans capturer', () {
      final base = _capturableState();
      final state = base.copyWith(
        table: const [
          ChkobbaCard(suit: Suit.deniers, rank: 9, id: 'table-9'),
        ],
      );
      final move = chooseOpponentMove(
        state,
        AiLevel.facile,
        random: () => 0.0,
      );
      expect(move.capture, isFalse);
      expect(['o-7', 'o-2'], contains(move.cardId));
    });
  });
}
