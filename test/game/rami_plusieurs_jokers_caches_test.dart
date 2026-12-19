// Rami directe (#2036) : un paquet peut avoir plusieurs jokers cachés (dame puis roi sur deux
// jokers du même paquet). L'annulation les restaure tous, et l'ancien format se charge encore.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

List<String> ids(List<RamiCard> cards) => [for (final card in cards) card.id];

// Paquet déjà sur le tapis : 10♦ J♦ [joker] [joker] A♦.
RamiState twoJokersScene() {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  final staged = [
    c(Suit.deniers, 2, 'd2'),
    c(Suit.deniers, 3, 'd3'),
    c(Suit.deniers, 4, 'd4'),
  ];
  final existing = [
    c(Suit.deniers, 10, 'd10'),
    c(Suit.deniers, 11, 'dj'),
    joker('jk1'),
    joker('jk2'),
    c(Suit.deniers, 14, 'da'),
  ];
  final myHand = [
    c(Suit.deniers, 12, 'dq'),
    c(Suit.deniers, 13, 'dk'),
    c(Suit.coupes, 7, 'x'),
  ];
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [false, false, false, false],
    staged: [staged],
    table: [
      Meld(id: 'S1', cards: staged, owner: 0),
      Meld(id: 'E1', cards: existing, owner: 1),
    ],
    hands: [myHand, [], [], []],
    turnMeldIds: const ['S1'],
  );
}

Meld meldById(RamiState state, String id) =>
    state.table.firstWhere((meld) => meld.id == id);

void main() {
  test('dame puis roi sur deux jokers du même paquet (#2036)', () {
    final afterQueen = layOff(twoJokersScene(), 'dq', 'E1');
    expect(afterQueen.hiddenJokers['E1']!.length, 1);

    final afterKing = layOff(afterQueen, 'dk', 'E1');
    final e1 = meldById(afterKing, 'E1');

    expect(ids(e1.cards), ['d10', 'dj', 'dq', 'dk', 'da']);
    expect(afterKing.hiddenJokers['E1']!.length, 2);
    expect(ids(afterKing.hands[0]), ['x']);
  });

  test('annulation : les deux jokers reviennent à leur place (#2036)', () {
    final first = layOff(twoJokersScene(), 'dq', 'E1');
    final afterKing = layOff(first, 'dk', 'E1');
    final cancelled = cancelStaged(afterKing);
    final e1 = meldById(cancelled, 'E1');

    expect(ids(e1.cards), ['d10', 'dj', 'jk1', 'jk2', 'da']);
    expect(ids(cancelled.hands[0]), containsAll(['x', 'dq', 'dk']));
    expect(cancelled.hiddenJokers, isEmpty);
  });

  test('ancien format de jokers cachés lu toujours (#2036)', () {
    final afterQueen = layOff(twoJokersScene(), 'dq', 'E1');
    final json = afterQueen.toJson();
    json['hiddenJokers'] = {
      'E1': afterQueen.hiddenJokers['E1']!.single.toJson(),
    };

    final restored = RamiState.fromJson(json);
    final slot = restored.hiddenJokers['E1']!.single;

    expect(slot.card.id, 'jk1');
    expect(slot.index, 2);
  });
}
