// Rami directe après un paquet posé sous la mise min : le joueur pose 1 paquet qui n'atteint
// pas la mise min (il reste en attente), puis pose une carte sur le paquet d'un autre joueur
// en remplacement du joker : ce joker se cache, la carte prend sa place (#1392).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

List<String> ids(List<RamiCard> cards) => [for (final card in cards) card.id];

final staged = [
  c(Suit.deniers, 2, 'd2'),
  c(Suit.deniers, 3, 'd3'),
  c(Suit.deniers, 4, 'd4'),
];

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
      [...staged, c(Suit.deniers, 12, 'dq'), c(Suit.coupes, 7, 'x')],
      [],
      [],
      [],
    ],
    turnMeldIds: const [],
  );
}

Meld meldOf(RamiState state, String id) =>
    state.table.firstWhere((m) => m.id == id);

void main() {
  test('paquet sous mise min reste en attente', () {
    final state = scene();
    final posed = poseMeld(state, ['d2', 'd3', 'd4']);
    final points = pointsOf(posed.staged.single);

    expect(posed.opened[0], isFalse);
    expect(posed.staged.length, 1);
    expect(points < minOpening(state), isTrue);
  });

  test('carte sur paquet adverse remplace le joker', () {
    final posed = poseMeld(scene(), ['d2', 'd3', 'd4']);
    final after = layOff(posed, 'dq', 'E1');
    final cards = ids(meldOf(after, 'E1').cards);

    expect(cards, ['d10', 'dj', 'dq', 'dk']);
    expect(after.hiddenJokers['E1']!.single.card.id, 'jk');
    expect(ids(after.hands[0]).contains('dq'), isFalse);
    expect(after.opened[0], isFalse);
  });

  test('annulation remet le joker à sa place', () {
    final posed = poseMeld(scene(), ['d2', 'd3', 'd4']);
    final cancelled = cancelStaged(layOff(posed, 'dq', 'E1'));
    final cards = ids(meldOf(cancelled, 'E1').cards);

    expect(cards, ['d10', 'dj', 'jk', 'dk']);
    expect(cancelled.hiddenJokers, isEmpty);
    expect(ids(cancelled.hands[0]).contains('dq'), isTrue);
  });
}
