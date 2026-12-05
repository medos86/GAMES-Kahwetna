// Joker en bout de suite : une carte posée du côté opposé étend la suite, le joker reste (issue #1421).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(RamiSuit suit, int rank, [String? id]) =>
    RamiCard(id: id ?? '${suit.name}-$rank', suit: suit, rank: rank);

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

/// Partie en cours : seat 0 ouvert, un seul paquet m1 sur le tapis.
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

void main() {
  test('10-V-D-[joker] + 9 à gauche : le 9 étend la suite, le joker reste roi', () {
    final s = _withMeld(
      [
        _c(RamiSuit.batons, 10, 'b10'),
        _c(RamiSuit.batons, 11, 'bv'),
        _c(RamiSuit.batons, 12, 'bd'),
        _joker,
      ],
      [_c(RamiSuit.batons, 9, 'b9'), _c(RamiSuit.coupes, 2, 'x')],
    );
    final next = layOff(s, 'b9', 'm1', left: true);

    final cards = next.table.single.cards;
    expect(cards.length, 5);
    expect(cards.first.id, 'b9');
    expect(cards.last.isJoker, isTrue, reason: 'le joker doit rester en bout');
    expect(next.hands[0].any((card) => card.isJoker), isFalse,
        reason: 'le joker ne revient pas en main');
    // 9 + 10 + V + D + joker-roi (10) = 49
    expect(pointsOf(cards), 9 + 10 + 10 + 10 + 10);
  });

  test('[joker]-4-5-6 + 7 à droite : le 7 étend la suite, le joker reste en tête', () {
    final s = _withMeld(
      [
        _joker,
        _c(RamiSuit.coupes, 4, 'c4'),
        _c(RamiSuit.coupes, 5, 'c5'),
        _c(RamiSuit.coupes, 6, 'c6'),
      ],
      [_c(RamiSuit.coupes, 7, 'c7'), _c(RamiSuit.epees, 2, 'x')],
    );
    final next = layOff(s, 'c7', 'm1');

    final cards = next.table.single.cards;
    expect(cards.length, 5);
    expect(cards.first.isJoker, isTrue, reason: 'le joker doit rester en tête');
    expect(cards.last.id, 'c7');
    expect(next.hands[0].any((card) => card.isJoker), isFalse);
    // joker-3 + 4 + 5 + 6 + 7 = 25
    expect(pointsOf(cards), 3 + 4 + 5 + 6 + 7);
  });
}
