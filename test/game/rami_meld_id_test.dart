// Régression #450 : deux combinaisons de même id sur la table ne doivent pas bloquer l'IA.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank) =>
    RamiCard(id: '${suit.name}-$rank', suit: suit, rank: rank);

void main() {
  group('Rami : ids de combinaisons (#450)', () {
    test('la 2e combinaison de même id ne bloque pas l IA', () {
      final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
      // Deux combinaisons partagent l'id « a » : layOff ne voit que la première.
      final state = base.copyWith(
        phase: RamiPhase.play,
        turn: 0,
        hands: [
          [c(Suit.coupes, 5), c(Suit.batons, 12)],
          base.hands[1],
          base.hands[2],
          base.hands[3],
        ],
        table: [
          Meld(
            id: 'a',
            cards: [
              c(Suit.epees, 7),
              c(Suit.epees, 8),
              c(Suit.epees, 9),
            ],
          ),
          Meld(
            id: 'a',
            cards: [
              c(Suit.coupes, 2),
              c(Suit.coupes, 3),
              c(Suit.coupes, 4),
            ],
          ),
        ],
        opened: [true, true, true, true],
        staged: const [],
        takenId: null,
        firstTour: false,
      );

      final next = aiStep(state, AiLevel.facile, () => 0.99);

      expect(
        identical(next, state),
        isFalse,
        reason: "l'IA doit jouer (pose ou défausse), jamais rester bloquée",
      );
    });
  });
}
