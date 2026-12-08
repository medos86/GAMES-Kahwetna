// Joker en bout de suite : il garde sa place, une pose qui le ferait glisser vers un trou
// intérieur est refusée (7-8-9-[joker=10] + 5 refusé ; + 6 accepté).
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

void main() {
  test('7-8-9-[joker] : un 5 posé à gauche est refusé, le joker reste à 10', () {
    final s = _withMeld(_meld789(), [_c(Suit.batons, 5, 'b5'), _c(Suit.coupes, 2, 'x')]);
    final next = layOff(s, 'b5', 'm1', left: true);

    expect(next.table.single.cards.length, 4);
    expect(next.table.single.cards.last.isJoker, isTrue);
    expect(next.hands[0].any((card) => card.id == 'b5'), isTrue);
  });

  test('7-8-9-[joker] : un 5 posé à droite est refusé aussi', () {
    final s = _withMeld(_meld789(), [_c(Suit.batons, 5, 'b5'), _c(Suit.coupes, 2, 'x')]);
    final next = layOff(s, 'b5', 'm1');

    expect(next.table.single.cards.length, 4);
    expect(next.table.single.cards.last.isJoker, isTrue);
  });

  test('7-8-9-[joker] : un 6 posé à gauche est accepté, le joker reste à 10', () {
    final s = _withMeld(_meld789(), [_c(Suit.batons, 6, 'b6'), _c(Suit.coupes, 2, 'x')]);
    final next = layOff(s, 'b6', 'm1', left: true);

    final cards = next.table.single.cards;
    expect(cards.length, 5);
    expect(cards.map((c) => c.id).toList(), ['b6', 'b7', 'b8', 'b9', 'joker-0']);
    expect(cards.last.isJoker, isTrue);
  });
}
