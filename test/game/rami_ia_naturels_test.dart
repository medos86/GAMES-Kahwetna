// Issue #1533 : l'IA privilégie les combinaisons naturelles et garde le joker en main.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

void main() {
  // Main de l'IA (siège 1) : deux combinaisons naturelles complètes et un joker.
  final hand = [
    const RamiCard(id: 'joker-0', suit: null, rank: 0),
    c(Suit.epees, 4, 'a'),
    c(Suit.epees, 5, 'b'),
    c(Suit.epees, 6, 'c'),
    c(Suit.coupes, 9, 'd'),
    c(Suit.deniers, 9, 'e'),
    c(Suit.batons, 9, 'f'),
  ];

  for (final level in AiLevel.values) {
    test('IA ${level.name} pose des naturels avant le joker (#1533)', () {
      final state = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0).copyWith(
        phase: RamiPhase.play,
        turn: 1,
        hands: [
          [c(Suit.batons, 3, 'x')],
          [...hand],
          [c(Suit.batons, 4, 'y')],
          [c(Suit.batons, 6, 'z')],
        ],
        discard: [c(Suit.deniers, 2, 'top')],
        opened: [false, false, false, false],
        table: const [],
        staged: const [],
        takenId: null,
        firstTour: true,
      );

      final after = aiStep(state, level, () => 0.0);

      final jokerOnTable = after.table
          .any((meld) => meld.cards.any((card) => card.isJoker));
      expect(jokerOnTable, isFalse,
          reason: 'le joker ne doit pas être posé alors que des naturels suffisent');
    });
  }
}
