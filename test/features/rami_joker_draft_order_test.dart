// Un nouveau paquet posé en glissant les cartes doit donner le même résultat quel que soit l'ordre de glisser (issue #1687).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(Suit suit, int rank) =>
    RamiCard(id: '${suit.name}-$rank', suit: suit, rank: rank);

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

void main() {
  final hand = [
    _c(Suit.coupes, 5),
    _c(Suit.coupes, 6),
    _c(Suit.coupes, 7),
    _joker,
    _c(Suit.pique, 9), // reste en main : la pose ne vide pas la main
  ];

  test('sortIdsByHand suit l\'ordre de la main, pas l\'ordre de glisser', () {
    final dragged = ['joker-0', 'coupes-7', 'coupes-5', 'coupes-6'];
    expect(sortIdsByHand(dragged, hand),
        ['coupes-5', 'coupes-6', 'coupes-7', 'joker-0']);
  });

  test('même paquet glissé dans deux ordres donne la même table', () {
    RamiState tableFrom(List<String> ids) {
      final ordered = sortIdsByHand(ids, hand);
      return poseMeld(_stateWith(hand), ordered);
    }

    final a = tableFrom(['joker-0', 'coupes-7', 'coupes-5', 'coupes-6']);
    final b = tableFrom(['coupes-5', 'coupes-6', 'coupes-7', 'joker-0']);
    expect(a.table, isNotEmpty);
    expect(a.table.single.cards.map((c) => c.id),
        b.table.single.cards.map((c) => c.id));
  });
}

RamiState _stateWith(List<RamiCard> hand) => RamiState(
      targetScore: 101,
      round: 1,
      dealer: 0,
      turn: 0,
      phase: RamiPhase.play,
      stock: const [],
      discard: const [],
      hands: [hand, const [], const [], const []],
      table: const [],
      opened: const [true, true, true, true],
      staged: const [],
      takenId: null,
      scores: const [0, 0, 0, 0],
      roundResult: null,
      matchWinner: null,
      lastOpening: null,
    );
