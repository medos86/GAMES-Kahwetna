// Régression #458 : pioche épuisée et garde-fou atteint = manche terminée sans gagnant.
// Avec des recyclages restants, la défausse redevient pioche (#646).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank) =>
    RamiCard(id: '${suit.name}-$rank', suit: suit, rank: rank);

void main() {
  group('Rami : pioche épuisée (#458)', () {
    test('pioche vide et garde-fou atteint : la manche se termine sans gagnant',
        () {
      final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
      final state = base.copyWith(
        phase: RamiPhase.draw,
        turn: 0,
        stock: const [],
        discard: [
          c(Suit.epees, 2),
          c(Suit.coupes, 3),
          c(Suit.batons, 4),
        ],
        recycles: ramiMaxRecycles,
      );

      final next = drawStock(state);

      expect(next.phase, RamiPhase.end);
      expect(next.roundResult!.winner, isNull);
    });
  });
}
