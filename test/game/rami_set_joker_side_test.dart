// Brelan avec joker : pas de côté (les cartes sont interchangeables).
// Le 9 posé à droite ou à gauche doit reprendre le joker, en partie normale comme en rami directe.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

const jokerCard = RamiCard(id: 'joker-0', suit: null, rank: 0);

RamiState base({
  required List<RamiCard> hand,
  required List<bool> opened,
  required List<Meld> table,
  required List<List<RamiCard>> staged,
  Map<String, JokerSlot> hidden = const {},
}) =>
    dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0).copyWith(
      phase: RamiPhase.play,
      turn: 0,
      hands: [
        hand,
        [c(Suit.coupes, 2, 'o1')],
        [c(Suit.coupes, 3, 'o2')],
        [c(Suit.coupes, 4, 'o3')],
      ],
      discard: [c(Suit.deniers, 12, 'top')],
      opened: opened,
      table: table,
      staged: staged,
      layOffs: const {},
      takenId: null,
      firstTour: false,
      hiddenJokers: hidden,
    );

// Brelan de 9 avec joker en tête : joker, 9 de trèfle, 9 de carreau, 9 de cœur.
final brelan4 = [
  jokerCard,
  c(Suit.coupes, 9, 'k9'),
  c(Suit.deniers, 9, 'd9'),
  c(Suit.batons, 9, 'b9'),
];

// Brelan de 3 : joker en tête, deux 9.
final brelan3 = [
  jokerCard,
  c(Suit.coupes, 9, 'k9'),
  c(Suit.deniers, 9, 'd9'),
];

void main() {
  group('partie normale (ouverte) : le joker est repris', () {
    test('9 de pique déposé à droite reprend le joker', () {
      final state = base(
        hand: [c(Suit.epees, 9, 'p9'), c(Suit.epees, 2, 'x2')],
        opened: [true, false, false, false],
        table: [Meld(id: 'm9', cards: brelan4, owner: 0)],
        staged: const [],
      );
      final next = layOff(state, 'p9', 'm9');
      expect(identical(next, state), isFalse);
      expect(next.hands[0].any((card) => card.id == 'joker-0'), isTrue);
      expect(next.hands[0].any((card) => card.id == 'p9'), isFalse);
      final meld = next.table.firstWhere((m) => m.id == 'm9');
      expect(meld.cards.any((card) => card.isJoker), isFalse);
      expect(meld.cards.length, 4);
    });

    test('9 de pique déposé à gauche reprend aussi le joker', () {
      final state = base(
        hand: [c(Suit.epees, 9, 'p9'), c(Suit.epees, 2, 'x2')],
        opened: [true, false, false, false],
        table: [Meld(id: 'm9', cards: brelan4, owner: 0)],
        staged: const [],
      );
      final next = layOff(state, 'p9', 'm9', left: true);
      expect(next.hands[0].any((card) => card.id == 'joker-0'), isTrue);
    });

    test('brelan de 3 (joker gardé) : le 9 se pose à droite, le joker reste', () {
      final state = base(
        hand: [c(Suit.epees, 9, 'p9'), c(Suit.epees, 2, 'x2')],
        opened: [true, false, false, false],
        table: [Meld(id: 'm9', cards: brelan3, owner: 0)],
        staged: const [],
      );
      final next = layOff(state, 'p9', 'm9');
      expect(identical(next, state), isFalse);
      expect(next.hands[0].any((card) => card.id == 'joker-0'), isFalse);
      final meld = next.table.firstWhere((m) => m.id == 'm9');
      expect(meld.cards.any((card) => card.isJoker), isTrue);
      expect(meld.cards.length, 4);
    });
  });

  group('rami directe (posé ce tour) : le joker reste caché', () {
    test('9 de pique déposé à droite prend la place du joker', () {
      final state = base(
        hand: [c(Suit.epees, 9, 'p9'), c(Suit.epees, 2, 'x2')],
        opened: [false, false, false, false],
        table: [Meld(id: 'm9', cards: brelan4, owner: 0)],
        staged: [brelan4],
      );
      final next = layOff(state, 'p9', 'm9');
      expect(identical(next, state), isFalse);
      expect(next.hiddenJokers.containsKey('m9'), isTrue);
      expect(next.hands[0].any((card) => card.id == 'p9'), isFalse);
      expect(next.hands[0].any((card) => card.id == 'joker-0'), isFalse);
    });
  });
}
