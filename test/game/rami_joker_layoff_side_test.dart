// Pose d'un joker sur un paquet du tapis : côté gauche ou droite choisi (issue #1092).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(RamiSuit suit, int rank, [String? id]) =>
    RamiCard(id: id ?? '${suit.name}-$rank', suit: suit, rank: rank);

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

/// Partie en cours : seat 0 ouvert, un seul paquet m1 sur le tapis, main de seat 0 donnée.
RamiState _withMeld(List<RamiCard> meld, List<RamiCard> hand) {
  final base = fixedDeal();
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
  final fiveSixSeven = [
    _c(RamiSuit.coupes, 5),
    _c(RamiSuit.coupes, 6),
    _c(RamiSuit.coupes, 7),
  ];

  test('joker posé à gauche du paquet : il vaut 4 et part en tête', () {
    final s = _withMeld(fiveSixSeven, [_joker, _c(RamiSuit.epees, 9, 'x'), _c(RamiSuit.epees, 3, 'y')]);
    final next = layOff(s, 'joker-0', 'm1', left: true);
    final cards = next.table.single.cards;
    expect(identical(next, s), isFalse);
    expect(cards.first.isJoker, isTrue);
    expect(pointsOf(cards), 4 + 5 + 6 + 7);
  });

  test('joker posé à droite du paquet : il vaut 8 et finit la suite', () {
    final s = _withMeld(fiveSixSeven, [_joker, _c(RamiSuit.epees, 9, 'x'), _c(RamiSuit.epees, 3, 'y')]);
    final next = layOff(s, 'joker-0', 'm1');
    final cards = next.table.single.cards;
    expect(cards.last.isJoker, isTrue);
    expect(pointsOf(cards), 5 + 6 + 7 + 8);
  });

  test('joker à gauche puis carte naturelle à droite : le joker reste à gauche', () {
    final s = _withMeld(
        [_joker, ...fiveSixSeven], [_c(RamiSuit.coupes, 8, 'h8'), _c(RamiSuit.epees, 3, 'y')]);
    final next = layOff(s, 'h8', 'm1');
    expect(next.table.single.cards.first.isJoker, isTrue);
    expect(pointsOf(next.table.single.cards), 4 + 5 + 6 + 7 + 8);
  });

  test('joker à gauche d\'un As bas (As-2-3) : refusé, il ne peut pas être avant l\'As', () {
    final s = _withMeld([
      _c(RamiSuit.coupes, 1),
      _c(RamiSuit.coupes, 2),
      _c(RamiSuit.coupes, 3),
    ], [_joker, _c(RamiSuit.epees, 9, 'x'), _c(RamiSuit.epees, 3, 'y')]);
    expect(identical(layOff(s, 'joker-0', 'm1', left: true), s), isTrue);
  });

  test('joker à droite d\'un As bas (As-2-3) : accepté, il vaut 4', () {
    final s = _withMeld([
      _c(RamiSuit.coupes, 1),
      _c(RamiSuit.coupes, 2),
      _c(RamiSuit.coupes, 3),
    ], [_joker, _c(RamiSuit.epees, 9, 'x'), _c(RamiSuit.epees, 3, 'y')]);
    final next = layOff(s, 'joker-0', 'm1');
    expect(next.table.single.cards.last.isJoker, isTrue);
    expect(pointsOf(next.table.single.cards), 1 + 2 + 3 + 4);
  });

  test('extendMeld à gauche met la carte en tête, sans toucher au reste', () {
    final cards = extendMeld(fiveSixSeven, _joker, left: true);
    expect(cards.first.isJoker, isTrue);
    expect(cards.length, 4);
  });
}
