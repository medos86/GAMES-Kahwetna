// Rami directe (#1392) : une carte remplace le joker d'un paquet posé ce tour, sans le prendre.
// Le joker reste caché ; l'annulation remet la carte en main et le joker à sa place.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(RamiSuit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

List<String> ids(List<RamiCard> cards) => [for (final card in cards) card.id];

RamiState scene({
  required List<RamiCard> hand,
  required List<RamiCard> group,
}) {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [false, false, false, false],
    staged: [group],
    table: [Meld(id: 'S1', cards: group, owner: 0)],
    hands: [hand, [], [], []],
    turnMeldIds: const ['S1'],
  );
}

void main() {
  final group = [
    c(RamiSuit.epees, 8, '8s'),
    joker('jk'),
    c(RamiSuit.batons, 8, '8c'),
  ];
  final hand = [
    c(RamiSuit.coupes, 8, '8h'),
    c(RamiSuit.deniers, 2, 'x'),
    c(RamiSuit.deniers, 5, 'y'),
  ];

  test('la carte prend la place du joker, sans le prendre (#1392)', () {
    final state = scene(hand: hand, group: group);
    final after = layOff(state, '8h', 'S1');

    expect(ids(after.table.single.cards), ['8s', '8h', '8c']);
    expect(ids(after.hands[0]), ['x', 'y']);
    expect(after.hiddenJokers.containsKey('S1'), isTrue);
    expect(canDiscard(after), isFalse);
  });

  test('annulation : la carte revient en main, le joker à sa place (#1392)', () {
    final state = scene(hand: hand, group: group);
    final replaced = layOff(state, '8h', 'S1');
    final cancelled = cancelStaged(replaced);

    expect(ids(cancelled.table.single.cards), ['8s', 'jk', '8c']);
    expect(ids(cancelled.hands[0]), ['x', 'y', '8h']);
    expect(cancelled.hiddenJokers, isEmpty);
    expect(cancelled.staged, isEmpty);
  });
}
