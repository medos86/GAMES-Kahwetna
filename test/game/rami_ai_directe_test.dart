// Rami directe de l'IA (#1555) : sans mise min, une IA non ouverte gagne si tout son jeu
// peut être posé (au moins un paquet, puis le reste sur la table), la dernière carte défaussée.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(Suit suit, int rank, String id) =>
    RamiCard(id: id, suit: suit, rank: rank);

RamiState scene({
  required List<RamiCard> hand,
  List<Meld> table = const [],
}) {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [false, false, false, false],
    table: table,
    hands: [hand, [], [], []],
  );
}

RamiState playOut(RamiState start) {
  var state = start;
  for (var i = 0; i < 30 && state.phase == RamiPhase.play; i++) {
    state = aiStep(state, AiLevel.moyen, () => 0.0);
  }
  return state;
}

void main() {
  test('IA gagne en rami directe sans mise min (#1555)', () {
    // Brelan de 7 + suite de 2-3-4 de carreau (30 pts, sous 51) + une carte à défausser.
    final state = scene(hand: [
      c(Suit.coupes, 7, '7h'),
      c(Suit.epees, 7, '7s'),
      c(Suit.batons, 7, '7c'),
      c(Suit.deniers, 2, '2d'),
      c(Suit.deniers, 3, '3d'),
      c(Suit.deniers, 4, '4d'),
      c(Suit.batons, 9, '9c'),
    ]);

    final end = playOut(state);

    expect(end.phase, RamiPhase.end);
    expect(end.roundResult?.winner, 0);
    expect(end.opened[0], isFalse);
  });

  test('IA gagne en posant une carte sur le tapis (#1555)', () {
    // Le 8 de coeur se pose sur la suite 5-6-7 de coeur du tapis : pas de défausse de ce 8.
    final table = [
      Meld(
        id: 'T1',
        cards: [
          c(Suit.coupes, 5, '5h'),
          c(Suit.coupes, 6, '6h'),
          c(Suit.coupes, 7, '7h2'),
        ],
        owner: 1,
      ),
    ];
    final state = scene(
      table: table,
      hand: [
        c(Suit.epees, 7, '7s'),
        c(Suit.batons, 7, '7c'),
        c(Suit.deniers, 7, '7d'),
        c(Suit.deniers, 2, '2d'),
        c(Suit.deniers, 3, '3d'),
        c(Suit.deniers, 4, '4d'),
        c(Suit.coupes, 8, '8h'),
        c(Suit.coupes, 9, '9h'),
      ],
    );

    final end = playOut(state);

    expect(end.phase, RamiPhase.end);
    expect(end.roundResult?.winner, 0);
  });

  test('IA sans victoire possible : rien de partiel (#1555)', () {
    // Deux cartes (9 de carreau, roi de trèfle) ne peuvent ni être posées ni tomber sur le tapis.
    final state = scene(hand: [
      c(Suit.coupes, 7, '7h'),
      c(Suit.epees, 7, '7s'),
      c(Suit.batons, 7, '7c'),
      c(Suit.deniers, 2, '2d'),
      c(Suit.deniers, 3, '3d'),
      c(Suit.deniers, 4, '4d'),
      c(Suit.deniers, 9, '9d'),
      c(Suit.batons, 13, 'kc'),
    ]);

    final after = aiStep(state, AiLevel.moyen, () => 0.0);

    expect(after.phase, RamiPhase.draw);
    expect(after.staged, isEmpty);
    expect(after.table, isEmpty);
  });
}
