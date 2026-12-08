// Joker en bout de suite : il garde sa place. 7-8-9-[J=10] refuse un 5,
// accepte un 6 à gauche (issue #1518).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(Suit suit, int rank, [String? id]) =>
    RamiCard(id: id ?? '${suit.name}-$rank', suit: suit, rank: rank);

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

RamiState _withMeld(List<RamiCard> meld, List<RamiCard> hand) {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [true, true, true, true],
    staged: const [],
    table: [Meld(id: 'm1', cards: meld, owner: 1)],
    hands: [hand, base.hands[1], base.hands[2], base.hands[3]],
  );
}

List<RamiCard> _meld789() => [
      _c(Suit.batons, 7, 'b7'),
      _c(Suit.batons, 8, 'b8'),
      _c(Suit.batons, 9, 'b9'),
      _joker,
    ];

RamiState _with5() => _withMeld(_meld789(), [
      _c(Suit.batons, 5, 'b5'),
      _c(Suit.coupes, 2, 'x'),
    ]);

RamiState _with6() => _withMeld(_meld789(), [
      _c(Suit.batons, 6, 'b6'),
      _c(Suit.coupes, 2, 'x'),
    ]);

void main() {
  test('5 posé à gauche de 7-8-9-[joker] est refusé', () {
    final next = layOff(_with5(), 'b5', 'm1', left: true);

    expect(next.table.single.cards.length, 4);
    expect(next.table.single.cards.last.isJoker, isTrue);
    expect(next.hands[0].any((card) => card.id == 'b5'), isTrue);
  });

  test('5 posé à droite de 7-8-9-[joker] est refusé aussi', () {
    final next = layOff(_with5(), 'b5', 'm1');

    expect(next.table.single.cards.length, 4);
    expect(next.table.single.cards.last.isJoker, isTrue);
  });

  test('6 à gauche de 7-8-9-[joker] est accepté, joker reste en bout', () {
    final next = layOff(_with6(), 'b6', 'm1', left: true);

    final cards = next.table.single.cards;
    expect(cards.length, 5);
    expect(
      cards.map((c) => c.id).toList(),
      ['b6', 'b7', 'b8', 'b9', 'joker-0'],
    );
    expect(cards.last.isJoker, isTrue);
  });
}
