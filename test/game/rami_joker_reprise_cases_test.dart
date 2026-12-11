// Cas de pose sur paquet avec joker : reprise seulement si la carte tombe à la
// place du joker (défauts de takeJoker et layOff, voir l'issue #1602).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(Suit suit, int rank, [String? id]) =>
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

bool _hasJoker(List<RamiCard> cards) => cards.any((card) => card.isJoker);

void main() {
  group('suite avec joker', () {
    test('6 sur 4-5-[joker]-7 : reprise', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _joker,
          _c(Suit.batons, 7, 'b7'),
        ],
        [_c(Suit.batons, 6, 'b6'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b6', 'm1');
      expect(_hasJoker(next.table.single.cards), isFalse);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('9 sur 4-5-[joker]-7 : refusé, le joker reste', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _joker,
          _c(Suit.batons, 7, 'b7'),
        ],
        [_c(Suit.batons, 9, 'b9'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b9', 'm1');
      expect(identical(next, s), isTrue);
    });

    test('8 sur 9-10-V-[joker] : le joker reste sur la table', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 9, 'b9'),
          _c(Suit.batons, 10, 'b10'),
          _c(Suit.batons, 11, 'bv'),
          _joker,
        ],
        [_c(Suit.batons, 8, 'b8'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b8', 'm1');
      expect(_hasJoker(next.table.single.cards), isTrue);
      expect(_hasJoker(next.hands[0]), isFalse);
    });

    test('7 sur [joker]-4-5-6 (côté opposé) : pose, joker en tête', () {
      final s = _withMeld(
        [
          _joker,
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _c(Suit.batons, 6, 'b6'),
        ],
        [_c(Suit.batons, 7, 'b7'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b7', 'm1');
      final cards = next.table.single.cards;
      expect(cards.length, 5);
      expect(cards.first.isJoker, isTrue);
    });

    test('3 sur [joker]-4-5-6 : le 3 tombe à la place du joker', () {
      final s = _withMeld(
        [
          _joker,
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _c(Suit.batons, 6, 'b6'),
        ],
        [_c(Suit.batons, 3, 'b3'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b3', 'm1');
      expect(_hasJoker(next.table.single.cards), isFalse);
      expect(_hasJoker(next.hands[0]), isTrue);
    });
  });

  group('brelan et carré avec joker', () {
    test('dame sur brelan dame-dame-[joker] : pose, pas de reprise', () {
      final s = _withMeld(
        [_c(Suit.batons, 12, 'd1'), _c(Suit.coupes, 12, 'd2'), _joker],
        [_c(Suit.epees, 12, 'd3'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'd3', 'm1');
      expect(next.table.single.cards.length, 4);
      expect(_hasJoker(next.table.single.cards), isTrue);
    });

    test('dame sur carré dame-dame-dame-[joker] : reprise du joker', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 12, 'd1'),
          _c(Suit.coupes, 12, 'd2'),
          _c(Suit.deniers, 12, 'd4'),
          _joker,
        ],
        [_c(Suit.epees, 12, 'd3'), _c(Suit.coupes, 5, 'z')],
      );
      final next = layOff(s, 'd3', 'm1');
      expect(_hasJoker(next.table.single.cards), isFalse);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('dame de même couleur que le brelan : refusé', () {
      final s = _withMeld(
        [_c(Suit.batons, 12, 'd1'), _c(Suit.coupes, 12, 'd2'), _joker],
        [_c(Suit.batons, 12, 'd3'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'd3', 'm1');
      expect(identical(next, s), isTrue);
    });
  });
}
