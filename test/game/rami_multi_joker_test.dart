// Suites avec plusieurs jokers : chaque joker occupe une position connue, une carte ne reprend
// que le joker situé à sa place (tableau des cas A à D, plusieurs jokers sur un même paquet).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(Suit suit, int rank, [String? id]) =>
    RamiCard(id: id ?? '${suit.name}-$rank', suit: suit, rank: rank);

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);
const _joker2 = RamiCard(id: 'joker-1', suit: null, rank: 0);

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

/// Rangs du paquet, joker = 0 : permet de vérifier l'ordre sur le tapis.
List<int> _shape(List<RamiCard> cards) =>
    [for (final card in cards) card.isJoker ? 0 : card.rank];

bool _hasJoker(List<RamiCard> cards) => cards.any((card) => card.isJoker);

void main() {
  group('A : 7 J J 10 V D (même couleur)', () {
    // Tapis : 7 en position 7, jokers en 8 et 9, 10 en 10, valet en 11, dame en 12.
    List<RamiCard> run() => [
          _c(Suit.batons, 7, 'b7'),
          _joker,
          _joker2,
          _c(Suit.batons, 10, 'b10'),
          _c(Suit.batons, 11, 'bv'),
          _c(Suit.batons, 12, 'bd'),
        ];

    test('A1 : 9 de même couleur reprend le joker en position 9', () {
      final s = _withMeld(run(), [
        _c(Suit.batons, 9, 'b9'),
        _c(Suit.coupes, 2, 'x'),
      ]);
      final next = layOff(s, 'b9', 'm1');
      expect(_shape(next.table.single.cards), [7, 0, 9, 10, 11, 12]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('A2 : 8 de même couleur reprend le joker en position 8', () {
      final s = _withMeld(run(), [
        _c(Suit.batons, 8, 'b8'),
        _c(Suit.coupes, 2, 'x'),
      ]);
      final next = layOff(s, 'b8', 'm1');
      expect(_shape(next.table.single.cards), [7, 8, 0, 10, 11, 12]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('A3 : 6 se pose à gauche, les jokers restent en 8 et 9', () {
      final s = _withMeld(run(), [
        _c(Suit.batons, 6, 'b6'),
        _c(Suit.coupes, 2, 'x'),
      ]);
      final next = layOff(s, 'b6', 'm1');
      expect(_shape(next.table.single.cards), [6, 7, 0, 0, 10, 11, 12]);
      expect(_hasJoker(next.hands[0]), isFalse);
    });

    test('A4 : 9 d\'une autre couleur est refusé', () {
      final s = _withMeld(run(), [
        _c(Suit.coupes, 9, 'c9'),
        _c(Suit.coupes, 2, 'x'),
      ]);
      expect(identical(layOff(s, 'c9', 'm1'), s), isTrue);
    });

    test('A5 : 10 de même couleur (doublon de rang) est refusé', () {
      final s = _withMeld(run(), [
        _c(Suit.batons, 10, 'b10b'),
        _c(Suit.coupes, 2, 'x'),
      ]);
      expect(identical(layOff(s, 'b10b', 'm1'), s), isTrue);
    });

    test('A6 : 9 puis 8 reprennent les deux jokers, un à un', () {
      final s = _withMeld(run(), [
        _c(Suit.batons, 9, 'b9'),
        _c(Suit.batons, 8, 'b8'),
        _c(Suit.coupes, 2, 'x'),
      ]);
      final first = layOff(s, 'b9', 'm1');
      expect(_shape(first.table.single.cards), [7, 0, 9, 10, 11, 12]);
      final second = layOff(first, 'b8', 'm1');
      expect(_shape(second.table.single.cards), [7, 8, 9, 10, 11, 12]);
      expect(second.hands[0].where((card) => card.isJoker).length, 2);
    });

    test('A7 : roi de même couleur se pose à droite, les jokers restent', () {
      final s = _withMeld(run(), [
        _c(Suit.batons, 13, 'bk'),
        _c(Suit.coupes, 2, 'x'),
      ]);
      final next = layOff(s, 'bk', 'm1');
      expect(_shape(next.table.single.cards), [7, 0, 0, 10, 11, 12, 13]);
      expect(_hasJoker(next.hands[0]), isFalse);
    });
  });

  group('B : deux jokers dans une suite plus longue', () {
    test('B1 : 6 reprend le joker en position 6, celui en 7 reste', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _joker,
          _joker2,
          _c(Suit.batons, 8, 'b8'),
          _c(Suit.batons, 9, 'b9'),
        ],
        [_c(Suit.batons, 6, 'b6'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b6', 'm1');
      expect(_shape(next.table.single.cards), [4, 5, 6, 0, 8, 9]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('B2 : 5 puis 7 reprennent chacun leur joker', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 4, 'b4'),
          _joker,
          _c(Suit.batons, 6, 'b6'),
          _joker2,
          _c(Suit.batons, 8, 'b8'),
        ],
        [
          _c(Suit.batons, 5, 'b5'),
          _c(Suit.batons, 7, 'b7'),
          _c(Suit.coupes, 2, 'x'),
        ],
      );
      final first = layOff(s, 'b5', 'm1');
      expect(_shape(first.table.single.cards), [4, 5, 6, 0, 8]);
      final second = layOff(first, 'b7', 'm1');
      expect(_shape(second.table.single.cards), [4, 5, 6, 7, 8]);
      expect(second.hands[0].where((card) => card.isJoker).length, 2);
    });

    test('B3 : 5 reprend le joker en 5, celui en 6 reste', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 3, 'b3'),
          _c(Suit.batons, 4, 'b4'),
          _joker,
          _joker2,
          _c(Suit.batons, 7, 'b7'),
        ],
        [_c(Suit.batons, 5, 'b5'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b5', 'm1');
      expect(_shape(next.table.single.cards), [3, 4, 5, 0, 7]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('B4 : 3 à gauche, les jokers en 5 et 7 restent', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 4, 'b4'),
          _joker,
          _c(Suit.batons, 6, 'b6'),
          _joker2,
          _c(Suit.batons, 8, 'b8'),
        ],
        [_c(Suit.batons, 3, 'b3'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b3', 'm1');
      expect(_shape(next.table.single.cards), [3, 4, 0, 6, 0, 8]);
      expect(_hasJoker(next.hands[0]), isFalse);
    });
  });

  group('C : joker en bout de suite', () {
    test('C1 : 3 reprend le joker en position 3, celui en 2 reste', () {
      final s = _withMeld(
        [
          _joker,
          _joker2,
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _c(Suit.batons, 6, 'b6'),
        ],
        [_c(Suit.batons, 3, 'b3'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b3', 'm1');
      expect(_shape(next.table.single.cards), [0, 3, 4, 5, 6]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('C2 : 7 reprend le joker en position 7, celui en 8 reste', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _c(Suit.batons, 6, 'b6'),
          _joker,
          _joker2,
        ],
        [_c(Suit.batons, 7, 'b7'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b7', 'm1');
      expect(_shape(next.table.single.cards), [4, 5, 6, 7, 0]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('C3 : 2 reprend le joker en position 2, celui en 3 reste', () {
      final s = _withMeld(
        [
          _joker,
          _joker2,
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _c(Suit.batons, 6, 'b6'),
        ],
        [_c(Suit.batons, 2, 'b2'), _c(Suit.coupes, 9, 'x')],
      );
      final next = layOff(s, 'b2', 'm1');
      expect(_shape(next.table.single.cards), [2, 0, 4, 5, 6]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('C4 : 7 à droite, les deux jokers restent en 2 et 3', () {
      final s = _withMeld(
        [
          _joker,
          _joker2,
          _c(Suit.batons, 4, 'b4'),
          _c(Suit.batons, 5, 'b5'),
          _c(Suit.batons, 6, 'b6'),
        ],
        [_c(Suit.batons, 7, 'b7'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'b7', 'm1');
      expect(_shape(next.table.single.cards), [0, 0, 4, 5, 6, 7]);
      expect(_hasJoker(next.hands[0]), isFalse);
    });
  });

  group('D : brelans et carrés, deux jokers (validé)', () {
    test('D1 : K d\'une 3e couleur sur K K J J reprend un joker', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 13, 'k1'),
          _c(Suit.coupes, 13, 'k2'),
          _joker,
          _joker2,
        ],
        [_c(Suit.epees, 13, 'k3'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'k3', 'm1');
      expect(_shape(next.table.single.cards), [13, 13, 13, 0]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });

    test('D2 : Q sur K K J J est refusé', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 13, 'k1'),
          _c(Suit.coupes, 13, 'k2'),
          _joker,
          _joker2,
        ],
        [_c(Suit.epees, 12, 'q1'), _c(Suit.coupes, 2, 'x')],
      );
      expect(identical(layOff(s, 'q1', 'm1'), s), isTrue);
    });

    test('D3 : K d\'une 3e couleur sur K K J pose sans reprise', () {
      final s = _withMeld(
        [_c(Suit.batons, 13, 'k1'), _c(Suit.coupes, 13, 'k2'), _joker],
        [_c(Suit.epees, 13, 'k3'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'k3', 'm1');
      expect(_shape(next.table.single.cards), [13, 13, 13, 0]);
      expect(_hasJoker(next.hands[0]), isFalse);
    });

    test('D4 : K d\'une 4e couleur sur K K K J reprend le joker (carré)', () {
      final s = _withMeld(
        [
          _c(Suit.batons, 13, 'k1'),
          _c(Suit.coupes, 13, 'k2'),
          _c(Suit.deniers, 13, 'k3'),
          _joker,
        ],
        [_c(Suit.epees, 13, 'k4'), _c(Suit.coupes, 2, 'x')],
      );
      final next = layOff(s, 'k4', 'm1');
      expect(_shape(next.table.single.cards), [13, 13, 13, 13]);
      expect(_hasJoker(next.hands[0]), isTrue);
    });
  });
}
