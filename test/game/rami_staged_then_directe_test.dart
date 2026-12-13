// Rami directe après un paquet posé sous la mise min : le joueur pose 1 paquet qui n'atteint
// pas la mise min (il reste en attente, staged), puis pose une carte sur le paquet d'un autre
// joueur en remplacement du joker : ce joker se cache, la carte prend sa place (#1392).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

List<String> ids(List<RamiCard> cards) => [for (final card in cards) card.id];

void main() {
  // Mon paquet posé ce tour : 2-3-4 de deniers, 9 points, sous la mise min (51).
  final staged = [
    c(Suit.deniers, 2, 'd2'),
    c(Suit.deniers, 3, 'd3'),
    c(Suit.deniers, 4, 'd4'),
  ];

  // Paquet d'un autre joueur (owner 1) : 10-V-[joker]-R de deniers, joker en position 3.
  final otherMeld = [
    c(Suit.deniers, 10, 'd10'),
    c(Suit.deniers, 11, 'dj'),
    joker('jk'),
    c(Suit.deniers, 13, 'dk'),
  ];

  RamiState scene() {
    final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
    return base.copyWith(
      phase: RamiPhase.play,
      turn: 0,
      firstTour: false,
      opened: [false, false, false, false],
      staged: const [],
      table: [Meld(id: 'E1', cards: otherMeld, owner: 1)],
      hands: [
        [
          ...staged,
          c(Suit.deniers, 12, 'dq'),
          c(Suit.coupes, 7, 'x'),
        ],
        [],
        [],
        [],
      ],
      turnMeldIds: const [],
    );
  }

  test('1 paquet sous la mise min reste en attente, sans ouvrir (#1392)', () {
    final state = scene();
    final posed = poseMeld(state, ['d2', 'd3', 'd4']);

    expect(posed.opened[0], isFalse);
    expect(posed.staged.length, 1);
    expect(ids(posed.staged.single), ['d2', 'd3', 'd4']);
    expect(posed.staged.single.fold<int>(0, (s, cd) => s + pointsOf(cd)),
        lessThan(minOpening(state)));
  });

  test('carte posée sur le paquet adverse : elle remplace le joker, sans le prendre',
      () {
    final posed = poseMeld(scene(), ['d2', 'd3', 'd4']);
    final after = layOff(posed, 'dq', 'E1');

    expect(ids(after.table.firstWhere((m) => m.id == 'E1').cards),
        ['d10', 'dj', 'dq', 'dk']);
    expect(after.hiddenJokers.containsKey('E1'), isTrue);
    expect(after.hiddenJokers['E1']!.card.id, 'jk');
    expect(after.hands[0].any((card) => card.id == 'dq'), isFalse);
    expect(after.hands[0].any((card) => card.id == 'jk'), isFalse);
    expect(after.opened[0], isFalse);
  });

  test('annulation après rami directe : joker remis à sa place, carte en main',
      () {
    final posed = poseMeld(scene(), ['d2', 'd3', 'd4']);
    final replaced = layOff(posed, 'dq', 'E1');
    final cancelled = cancelStaged(replaced);

    expect(ids(cancelled.table.firstWhere((m) => m.id == 'E1').cards),
        ['d10', 'dj', 'jk', 'dk']);
    expect(cancelled.hiddenJokers, isEmpty);
    expect(ids(cancelled.hands[0]), containsAll(['dq', 'x']));
  });
}
