// Loupe au toucher (#loupe) : la carte survolée s'ajoute à la sélection sans effacer les autres.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/rami.dart' as rules;

rules.RamiCard card(String id) =>
    rules.RamiCard(id: id, suit: rules.Suit.epees, rank: 5);

RamiController controllerWith(List<rules.RamiCard> hand) {
  final base = rules.dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  final state = base.copyWith(
    phase: rules.RamiPhase.play,
    turn: 0,
    staged: const [],
    opened: [false, false, false, false],
    lastOpening: 0,
    firstTour: false,
    hands: [hand, base.hands[1], base.hands[2], base.hands[3]],
  );
  final c = RamiController(
    targetScore: 100,
    difficulty: rules.AiLevel.facile,
    random: () => 0.0,
  );
  c.applySnapshot(state.toJson());
  return c;
}

void main() {
  test('addToSelection garde les cartes déjà sélectionnées', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.tap('a');
    c.addToSelection('b');
    expect(c.selected, containsAll(['a', 'b']));
    expect(c.selected.length, 2);
    c.dispose();
  });

  test('addToSelection sur une carte déjà sélectionnée ne change rien', () {
    final c = controllerWith([card('a'), card('b')]);
    c.tap('a');
    c.addToSelection('a');
    expect(c.selected, ['a']);
    c.dispose();
  });

  test('la loupe ajoute chaque carte survolée', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.tap('a');
    c.addToSelection('b');
    c.addToSelection('c');
    expect(c.selected, containsAll(['a', 'b', 'c']));
    expect(c.selected.length, 3);
    c.dispose();
  });
}
