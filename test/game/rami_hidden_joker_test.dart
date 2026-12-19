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
  required Map<String, List<JokerSlot>> hidden,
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
  final hiddenSlots = [hiddenSlot];

  group('défausse avec joker caché', () {
    test(
      'la dernière carte peut être défaussée (victoire, joker non repris)',
      () {
        final state = base(
          hand: [c(Suit.coupes, 10, 'last')],
          opened: [true, false, false, false],
          table: [stagedMeld],
          staged: [stagedMeld.cards],
          hidden: {'m1': hiddenSlots},
        );
        expect(canDiscard(state), isTrue);
        final next = discardCard(state, 'last');
        expect(next, isNot(same(state)));
        expect(next.hands[0].any((card) => card.id == 'jk'), isFalse);
      },
    );

    test(
      'défausse refusée avec plusieurs cartes : le joker reste caché',
      () {
        final state = base(
          hand: [c(Suit.coupes, 10, 'last'), c(Suit.coupes, 9, 'other')],
          opened: [true, false, false, false],
          table: [stagedMeld],
          staged: [stagedMeld.cards],
          hidden: {'m1': hiddenSlots},
        );
        expect(canDiscard(state), isFalse);
        final next = discardCard(state, 'last');
        expect(identical(next, state), isTrue);
        expect(next.hiddenJokers.containsKey('m1'), isTrue);
      },
    );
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
        hidden: {'m1': hiddenSlots},
      );
      final next = layOff(state, 'c6', 'm2');
      expect(identical(next, state), isFalse);
      // Le joker caché reste sur la table, il ne rentre pas en main (#1551).
      expect(next.hiddenJokers.containsKey('m1'), isTrue);
      expect(next.hands[0].any((card) => card.id == 'jk'), isFalse);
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
        hidden: {'m1': hiddenSlots},
      );
      // Le 2 de carreau ne forme pas de suite avec 3-4-5 de trèfle : refusé.
      final next = layOff(state, 'd2', 'm2');
      expect(identical(next, state), isTrue);
      expect(next.hiddenJokers.containsKey('m1'), isTrue);
    });
  });

  group('annulation avec joker caché (#1549)', () {
    test('paquet du tour retiré, cartes et joker revenus en main', () {
      final state = base(
        hand: [c(Suit.coupes, 10, 'x1'), c(Suit.deniers, 2, 'd2')],
        opened: [false, false, false, false],
        table: [stagedMeld],
        staged: [stagedMeld.cards],
        hidden: {'m1': hiddenSlots},
      );
      final next = cancelStaged(state);
      expect(next.table, isEmpty);
      expect(next.staged, isEmpty);
      expect(next.hiddenJokers, isEmpty);
      expect(next.turnMeldIds, isEmpty);
      final ids = next.hands[0].map((card) => card.id).toSet();
      expect(ids, {'x1', 'd2', 'e5', 'e6', 'e7', 'jk'});
      expect(next.hands[0].length, 6);
    });
  });
}
