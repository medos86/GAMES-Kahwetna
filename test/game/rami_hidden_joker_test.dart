// Joker caché (#1392, #1440) : il ne bloque plus la défausse ni la pose des autres cartes.
// Il revient en main ; si l'action est refusée, l'état d'origine (joker caché) est conservé.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

RamiState base({
  required List<RamiCard> hand,
  required List<bool> opened,
  required List<Meld> table,
  required List<List<RamiCard>> staged,
  required Map<String, JokerSlot> hidden,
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
      discard: [c(Suit.deniers, 9, 'top')],
      opened: opened,
      table: table,
      staged: staged,
      layOffs: const {},
      takenId: null,
      firstTour: false,
      hiddenJokers: hidden,
    );

void main() {
  // Paquet posé ce tour : 5-6-7 de piques, dont le 6 a remplacé le joker.
  final stagedMeld = Meld(id: 'm1', cards: [
    c(Suit.epees, 5, 'e5'),
    c(Suit.epees, 6, 'e6'),
    c(Suit.epees, 7, 'e7'),
  ]);
  final hiddenSlot = JokerSlot(card: joker('jk'), index: 1);

  group('défausse avec joker caché', () {
    test('la dernière carte peut être défaussée (joker revenu en main)', () {
      final state = base(
        hand: [c(Suit.coupes, 10, 'last')],
        opened: [true, false, false, false],
        table: [stagedMeld],
        staged: [stagedMeld.cards],
        hidden: {'m1': hiddenSlot},
      );
      expect(canDiscard(state), isTrue);
      final next = discardCard(state, 'last');
      expect(next, isNot(same(state)));
      expect(next.hiddenJokers, isEmpty);
      expect(next.discard.last.id, 'last');
      expect(next.hands[0].map((card) => card.id), ['jk']);
    });

    test('défausse refusée : le joker reste caché', () {
      // Avant ouverture, la main contient 1 carte mais le joker revenu fait 2 cartes :
      // la défausse est refusée et l'état d'origine est rendu tel quel.
      final state = base(
        hand: [c(Suit.coupes, 10, 'last')],
        opened: [false, false, false, false],
        table: [stagedMeld],
        staged: [stagedMeld.cards],
        hidden: {'m1': hiddenSlot},
      );
      final next = discardCard(state, 'last');
      expect(identical(next, state), isTrue);
      expect(next.hiddenJokers.containsKey('m1'), isTrue);
    });
  });

  group('pose avec joker caché', () {
    test('une autre carte peut être posée sur un paquet', () {
      final other = Meld(id: 'm2', cards: [
        c(Suit.coupes, 3, 'c3'),
        c(Suit.coupes, 4, 'c4'),
        c(Suit.coupes, 5, 'c5'),
      ]);
      final state = base(
        hand: [c(Suit.coupes, 6, 'c6'), c(Suit.deniers, 2, 'd2')],
        opened: [false, false, false, false],
        table: [stagedMeld, other],
        staged: [stagedMeld.cards],
        hidden: {'m1': hiddenSlot},
      );
      final next = layOff(state, 'c6', 'm2');
      expect(identical(next, state), isFalse);
      expect(next.hiddenJokers, isEmpty);
      expect(next.hands[0].any((card) => card.id == 'c6'), isFalse);
      expect(next.table.firstWhere((m) => m.id == 'm2').cards.length, 4);
    });

    test('pose refusée : le joker reste caché', () {
      final other = Meld(id: 'm2', cards: [
        c(Suit.coupes, 3, 'c3'),
        c(Suit.coupes, 4, 'c4'),
        c(Suit.coupes, 5, 'c5'),
      ]);
      final state = base(
        hand: [c(Suit.deniers, 2, 'd2'), c(Suit.deniers, 12, 'dq')],
        opened: [false, false, false, false],
        table: [stagedMeld, other],
        staged: [stagedMeld.cards],
        hidden: {'m1': hiddenSlot},
      );
      // Le 2 de carreau ne forme pas de suite avec 3-4-5 de trèfle : refusé.
      final next = layOff(state, 'd2', 'm2');
      expect(identical(next, state), isTrue);
      expect(next.hiddenJokers.containsKey('m1'), isTrue);
    });
  });

  group('annulation avec joker caché (#1549)', () {
    test('paquet posé ce tour : il disparaît et ses cartes plus le joker reviennent en main', () {
      final state = base(
        hand: [c(Suit.coupes, 10, 'x1'), c(Suit.deniers, 2, 'd2')],
        opened: [false, false, false, false],
        table: [stagedMeld],
        staged: [stagedMeld.cards],
        hidden: {'m1': hiddenSlot},
      );
      final next = cancelStaged(state);
      expect(next.table, isEmpty);
      expect(next.staged, isEmpty);
      expect(next.hiddenJokers, isEmpty);
      expect(next.turnMeldIds, isEmpty);
      expect(
        next.hands[0].map((card) => card.id).toSet(),
        {'x1', 'd2', 'e5', 'e6', 'e7', 'jk'},
      );
      expect(next.hands[0].length, 6);
    });
  });
}
