// Suite J(3) 4♣ J(5) 6♣ : un troisième joker doit pouvoir aller à gauche (2♣) ou à droite (7♣) (#2292).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_joker_zones.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard c(int rank, String id) =>
    RamiCard(id: id, suit: Suit.batons, rank: rank);

RamiCard joker(String id) => RamiCard(id: id, suit: null, rank: 0);

List<String> ids(List<RamiCard> cards) => [for (final card in cards) card.id];

RamiState scene(List<RamiCard> run) {
  final base = dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  return base.copyWith(
    phase: RamiPhase.play,
    turn: 0,
    firstTour: false,
    opened: [true, true, true, true],
    table: [Meld(id: 'R', cards: run, owner: 0)],
    hands: [
      [joker('j3'), c(9, 'x'), c(12, 'y')],
      [],
      [],
      [],
    ],
  );
}

void main() {
  final run = [joker('j1'), c(4, 'b4'), joker('j2'), c(6, 'b6')];

  test('les deux côtés sont proposés', () {
    expect(ramiJokerSides(scene(run), 'j3', 'R'), (left: true, right: true));
  });

  test('à droite : le joker prend la place du 7, les autres ne bougent pas',
      () {
    final next = layOff(scene(run), 'j3', 'R');
    expect(ids(next.table.single.cards), ['j1', 'b4', 'j2', 'b6', 'j3']);
  });

  test('à gauche : le joker prend la place du 2', () {
    final next = layOff(scene(run), 'j3', 'R', left: true);
    expect(ids(next.table.single.cards), ['j3', 'j1', 'b4', 'j2', 'b6']);
  });

  test('As haut : J D J As garde ses jokers', () {
    final high = [joker('j1'), c(12, 'bq'), joker('j2'), c(1, 'ba')];
    expect(ids(arrangeMeld(high)), ['j1', 'bq', 'j2', 'ba']);
  });
}
