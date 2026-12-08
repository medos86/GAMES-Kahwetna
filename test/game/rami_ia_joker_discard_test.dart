// Issue #1356 : l'IA ne défausse jamais un joker tant qu'une autre carte peut partir.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

void main() {
  // Main de l'IA (siège 1) : un joker et trois cartes sans combinaison possible.
  final hand = [
    const RamiCard(id: 'joker-0', suit: null, rank: 0),
    c(Suit.epees, 2, 'a'),
    c(Suit.coupes, 5, 'b'),
    c(Suit.deniers, 9, 'c'),
  ];

  for (final level in AiLevel.values) {
    test('IA ${level.name} ne défausse pas le joker (#1356)', () {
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

      expect(identical(after, state), isFalse,
          reason: "l'IA doit jouer un coup");
      expect(after.hands[1].any((card) => card.isJoker), isTrue,
          reason: 'le joker doit rester en main');
      expect(after.hands[1].length, hand.length - 1);
    });
  }
}
