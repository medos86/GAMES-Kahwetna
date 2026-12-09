// Dernière carte en main : seule la défausse est active, pas les paquets du tapis (#1565).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiState _openedGame(List<RamiCard> hand) {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [true, false, false, false],
    staged: const [],
    table: [
      Meld(
        id: 'm1',
        cards: [
          _c(Suit.epees, 3, 'e3'),
          _c(Suit.epees, 4, 'e4'),
          _c(Suit.epees, 5, 'e5'),
        ],
        owner: 0,
      ),
    ],
    hands: [hand, base.hands[1], base.hands[2], base.hands[3]],
  );
}

void main() {
  test('dernière carte : pose sur un paquet du tapis refusée', () {
    final state = _openedGame([_c(Suit.epees, 6, 'e6')]);
    final result = layOff(state, 'e6', 'm1');
    expect(identical(result, state), isTrue);
    expect(result.table.single.cards.length, 3);
  });

  test('dernière carte : la défausse reste active', () {
    final state = _openedGame([_c(Suit.epees, 6, 'e6')]);
    expect(canDiscard(state), isTrue);
    final discarded = discardCard(state, 'e6');
    expect(discarded.hands[0], isEmpty);
    expect(discarded.discard.last.id, 'e6');
  });

  test('deux cartes en main : la pose sur le tapis reste possible', () {
    final state = _openedGame([
      _c(Suit.epees, 6, 'e6'),
      _c(Suit.batons, 2, 'b2'),
    ]);
    final result = layOff(state, 'e6', 'm1');
    expect(identical(result, state), isFalse);
    expect(result.hands[0].any((c) => c.id == 'e6'), isFalse);
  });
}
