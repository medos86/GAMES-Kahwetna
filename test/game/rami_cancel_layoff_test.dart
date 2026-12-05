// Annulation d'une remise directe : une carte posée sur un paquet existant revient en main.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(RamiSuit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

void main() {
  test('annuler une remise directe rend aussi la carte posée sur un paquet existant', () {
    final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
    final existing = [
      _c(RamiSuit.epees, 3, 'e3'),
      _c(RamiSuit.epees, 4, 'e4'),
      _c(RamiSuit.epees, 5, 'e5'),
    ];
    final staged = [
      _c(RamiSuit.deniers, 9, 'd9'),
      _c(RamiSuit.coupes, 9, 'c9'),
      _c(RamiSuit.batons, 9, 'b9'),
    ];
    final state = base.copyWith(
      phase: RamiPhase.play,
      turn: 0,
      firstTour: false,
      opened: [false, false, false, false],
      staged: [staged],
      table: [
        Meld(id: 'm0', cards: staged, owner: 0),
        Meld(id: 'm1', cards: existing, owner: 0),
      ],
      hands: [
        [_c(RamiSuit.epees, 6, 'e6'), _c(RamiSuit.batons, 2, 'b2'), _c(RamiSuit.coupes, 2, 'c2')],
        base.hands[1],
        base.hands[2],
        base.hands[3],
      ],
    );

    final laid = layOff(state, 'e6', 'm1');
    expect(laid.hands[0].any((c) => c.id == 'e6'), isFalse);

    final cancelled = cancelStaged(laid);
    expect(cancelled.staged, isEmpty);
    expect(cancelled.layOffs, isEmpty);
    expect(cancelled.table.map((m) => m.id), ['m1']);
    expect(cancelled.table.single.cards.map((c) => c.id).toSet(), {'e3', 'e4', 'e5'});
    expect(cancelled.hands[0].any((c) => c.id == 'e6'), isTrue);
    expect(cancelled.hands[0].length, 4);
  });

  test('les cartes posées sur un paquet existant survivent à la sérialisation', () {
    final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
    final state = base.copyWith(
      layOffs: {
        'm1': [_c(RamiSuit.epees, 6, 'e6')],
      },
    );
    final restored = RamiState.fromJson(state.toJson());
    expect(restored.layOffs['m1']!.map((c) => c.id), ['e6']);
  });
}
