// Scène réelle : suite de carreaux déjà sur le tapis (posée par un autre joueur avant mon tour),
// j'ai posé mes paquets ce tour sans atteindre la mise min, puis je pose la dame de carreau
// sur la suite. Elle doit prendre la place du second joker (rami directe, #1392).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

List<String> ids(List<RamiCard> cards) => [for (final card in cards) card.id];

final run = [
  c(Suit.deniers, 6, 'd6'),
  c(Suit.deniers, 7, 'd7'),
  joker('j1'),
  c(Suit.deniers, 9, 'd9'),
  c(Suit.deniers, 10, 'd10'),
  c(Suit.deniers, 11, 'dj'),
  joker('j2'),
  c(Suit.deniers, 13, 'dk'),
  c(Suit.deniers, 14, 'da'),
];

final mine = [
  c(Suit.epees, 2, 'e2'),
  c(Suit.coupes, 2, 'c2'),
  c(Suit.batons, 2, 'b2'),
];

RamiState scene() {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [false, false, false, false],
    staged: [mine],
    table: [
      Meld(id: 'S1', cards: mine, owner: 0),
      Meld(id: 'E1', cards: run, owner: 1),
    ],
    hands: [
      [c(Suit.deniers, 12, 'dq'), c(Suit.coupes, 7, 'x')],
      [],
      [],
      [],
    ],
    turnMeldIds: const ['S1'],
  );
}

void main() {
  test('dame de carreau sur la suite existante remplace le joker', () {
    final state = scene();
    final after = layOff(state, 'dq', 'E1');
    final cards = ids(after.table.firstWhere((m) => m.id == 'E1').cards);

    // Attendu : la dame prend la place du joker j2, j2 caché.
    expect(identical(after, state), isFalse);
    expect(cards.contains('dq'), isTrue);
    expect(after.hiddenJokers.containsKey('E1'), isTrue);
    expect(ids(after.hands[0]).contains('dq'), isFalse);
  });
}
