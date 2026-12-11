// Issue #1594 : l'IA garde une carte posable sur le tapis (sauf double) et reprend un joker
// quand une pose le permet.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

const joker = RamiCard(id: 'j', suit: null, rank: 0);

RamiState _base({
  required List<List<RamiCard>> hands,
  required List<Meld> table,
  required List<bool> opened,
}) =>
    dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0).copyWith(
      phase: RamiPhase.play,
      turn: 1,
      hands: hands,
      discard: [c(Suit.deniers, 2, 'top')],
      opened: opened,
      table: table,
      staged: const [],
      takenId: null,
      firstTour: false,
    );

void main() {
  // Tapis : suite 2-3-4 de épées (id a2).
  final table = [
    Meld(
      id: 'a2',
      owner: 0,
      cards: [
        c(Suit.epees, 2, 'a2'),
        c(Suit.epees, 3, 'a3'),
        c(Suit.epees, 4, 'a4'),
      ],
    ),
  ];

  for (final level in AiLevel.values) {
    test(
        'IA ${level.name} ne défausse pas une carte posable sans double (#1594)',
        () {
      // Le 5 de épées se pose sur la suite du tapis, sans double en main.
      final state = _base(
        hands: [
          [c(Suit.batons, 3, 'x')],
          [
            c(Suit.epees, 5, 'p5'),
            c(Suit.coupes, 9, 'q9'),
            c(Suit.deniers, 12, 'r12'),
          ],
          [c(Suit.batons, 4, 'y')],
          [c(Suit.batons, 6, 'z')],
        ],
        table: table,
        opened: [false, false, false, false],
      );

      final after = aiStep(state, level, () => 0.0);

      expect(after.discard.last.id, isNot('p5'),
          reason: 'la carte posable doit rester en main');
    });
  }

  test('IA ouverte reprend le joker quand une pose le permet (#1594)', () {
    final jokerMeld = Meld(
      id: 'b6',
      owner: 0,
      cards: [c(Suit.epees, 6, 'b6'), c(Suit.epees, 7, 'b7'), joker],
    );
    final state = _base(
      hands: [
        [c(Suit.batons, 3, 'x')],
        [
          c(Suit.epees, 8, 'h8'),
          c(Suit.batons, 12, 'k12'),
          c(Suit.coupes, 9, 'q9'),
        ],
        [c(Suit.batons, 4, 'y')],
        [c(Suit.batons, 6, 'z')],
      ],
      table: [jokerMeld],
      opened: [true, true, true, true],
    );

    final after = aiStep(state, AiLevel.difficile, () => 0.0);

    expect(after.hands[1].any((card) => card.id == 'j'), isTrue,
        reason: "l'IA doit reprendre le joker du tapis");
    expect(after.hands[1].any((card) => card.id == 'h8'), isFalse,
        reason: 'la carte posée sort de la main');
  });
}
