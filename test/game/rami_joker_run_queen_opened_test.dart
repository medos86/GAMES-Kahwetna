// Scène de la photo : suite de carreaux 6-7-[joker]-9-10-J-[joker]-K-A, joueur déjà ouvert
// pendant ce tour. La dame de carreau devrait pouvoir prendre la place du second joker.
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

RamiState scene({required bool opened}) {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [opened, false, false, false],
    lastOpening: opened ? 60 : 0,
    turnOpenMin: opened ? 61 : 0,
    staged: const [],
    table: [Meld(id: 'E1', cards: run, owner: 1)],
    hands: [
      [c(Suit.deniers, 12, 'dq'), c(Suit.coupes, 7, 'x')],
      [],
      [],
      [],
    ],
    turnMeldIds: const [],
  );
}

void main() {
  test('après ouverture : la dame peut remplacer le joker de la suite', () {
    final state = scene(opened: true);
    final after = layOff(state, 'dq', 'E1');
    final cards = ids(after.table.firstWhere((m) => m.id == 'E1').cards);

    // Attendu : la dame entre dans la suite (refusé aujourd'hui, d'où l'échec).
    expect(identical(after, state), isFalse);
    expect(cards.contains('dq'), isTrue);
    expect(ids(after.hands[0]).contains('dq'), isFalse);
  });
}
