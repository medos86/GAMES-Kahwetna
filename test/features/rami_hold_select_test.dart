// Appui maintenu : la carte est sélectionnée sans désélectionner la sélection déjà faite.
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
  test('le bouton Trier alterne valeur puis couleur (#2209)', () {
    rules.RamiCard of(String id, rules.Suit suit, int rank) =>
        rules.RamiCard(id: id, suit: suit, rank: rank);
    final c = controllerWith([
      of('a', rules.Suit.epees, 9),
      of('b', rules.Suit.coupes, 3),
      of('c', rules.Suit.epees, 2),
    ]);
    List<String> ids() => [for (final card in c.displayed) card.id];
    c.sortNext();
    expect(ids(), ['c', 'b', 'a']);
    c.sortNext();
    final bySuit = ids();
    expect(bySuit, isNot(['c', 'b', 'a']));
    c.sortNext();
    expect(ids(), ['c', 'b', 'a']);
    c.dispose();
  });

  test('selectOnly garde seule la carte choisie', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.selectOnly('a');
    expect(c.selected, ['a']);
    c.selectOnly('b');
    expect(c.selected, ['b']);
    c.dispose();
  });

  test('glisser sur plusieurs cartes ne garde que la dernière', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.selectOnly('a');
    c.selectOnly('b');
    c.selectOnly('c');
    expect(c.selected, ['c']);
    c.dispose();
  });

  test('selectOnly sur la carte déjà seule sélectionnée ne change rien', () {
    final c = controllerWith([card('a'), card('b')]);
    c.selectOnly('a');
    c.selectOnly('a');
    expect(c.selected, ['a']);
    c.dispose();
  });

  test('selectOnly remplace une sélection multiple', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.tap('a');
    c.tap('b');
    c.selectOnly('c');
    expect(c.selected, ['c']);
    c.dispose();
  });

  test("selectOnly ne sélectionne qu'une carte d'un paquet lié", () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.tap('a');
    c.tap('b');
    c.linkSelected();
    c.tap('a');
    expect(c.selected.length, 2);
    c.selectOnly('a');
    expect(c.selected, ['a']);
    c.dispose();
  });

  test('appui maintenu sur carte déjà sélectionnée : sélection conservée', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.tap('a');
    c.tap('b');
    c.selectHeld('a');
    expect(c.selected, ['a', 'b']);
    c.dispose();
  });

  test('appui maintenu sur carte non sélectionnée : elle seule reste', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.tap('a');
    c.tap('b');
    c.selectHeld('c');
    expect(c.selected, ['c']);
    c.dispose();
  });

  test('glisser maintenu désélectionne la carte précédente', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.selectHeld('c');
    c.glideSelect('a', leaving: 'c');
    expect(c.selected, ['a']);
    c.glideSelect('b', leaving: 'a');
    expect(c.selected, ['b']);
    c.dispose();
  });

  test('glisser maintenu garde les cartes déjà sélectionnées', () {
    final c = controllerWith([card('a'), card('b'), card('c')]);
    c.tap('a');
    c.tap('b');
    c.selectHeld('a');
    final keep = {...c.selected}..remove('a');
    c.glideSelect('c', leaving: 'a', keep: keep);
    expect(c.selected, ['b', 'c']);
    c.glideSelect('b', leaving: 'c', keep: keep);
    expect(c.selected, ['b']);
    c.dispose();
  });

  test('glisser maintenu sur la même carte ne change rien', () {
    final c = controllerWith([card('a'), card('b')]);
    c.selectHeld('a');
    c.glideSelect('a', leaving: 'a');
    expect(c.selected, ['a']);
    c.dispose();
  });
}
