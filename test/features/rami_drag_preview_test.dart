// Aperçu du glisser depuis un paquet posé pendant le tour : seule une reprise acceptée par le moteur est montrée (#1395).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/rami.dart' as rules;

rules.RamiCard card(rules.Suit suit, int rank) =>
    rules.RamiCard(id: '${suit.name}-$rank', suit: suit, rank: rank);

/// Paquet A posé pendant le tour (7-8-9-10 de pique), main du joueur 0 avec un 12 de carreau.
RamiController controllerWith({
  required List<rules.RamiCard> meldCards,
  int turn = 0,
  bool opened = false,
}) {
  final base = rules.dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  final state = base.copyWith(
    phase: rules.RamiPhase.play,
    turn: turn,
    firstTour: false,
    hands: [
      [card(rules.Suit.deniers, 12), card(rules.Suit.coupes, 2)],
      for (final seat in [1, 2, 3]) base.hands[seat],
    ],
    table: [rules.Meld(id: 'A', cards: meldCards, owner: 0)],
    opened: [opened, false, false, false],
    staged: opened ? const [] : [meldCards],
    turnMeldIds: const ['A'],
    turnOpenMin: 0,
  );
  final c = RamiController(
    targetScore: 100,
    difficulty: rules.AiLevel.facile,
    random: () => 0.0,
  );
  c.applySnapshot(state.toJson());
  return c;
}

final meldA = [
  card(rules.Suit.epees, 7),
  card(rules.Suit.epees, 8),
  card(rules.Suit.epees, 9),
  card(rules.Suit.epees, 10),
];

void main() {
  const toHand = RamiDropHand('deniers-12', after: true);

  test('reprise valide vers la main : aperçu accepté', () {
    final c = controllerWith(meldCards: meldA);
    expect(c.canMoveFromMeld('epees-10', 'A', toHand), isTrue);
    c.dispose();
  });

  test('reprise refusée (paquet restant invalide) : aperçu refusé', () {
    final c = controllerWith(meldCards: meldA);
    // Retirer le 8 laisse 7-9-10 : invalide, donc aucun aperçu.
    expect(c.canMoveFromMeld('epees-8', 'A', toHand), isFalse);
    c.dispose();
  });

  test('hors de mon tour : aucun aperçu ni glisser possible', () {
    final c = controllerWith(meldCards: meldA, turn: 1);
    expect(c.canPlay, isFalse);
    expect(c.canMoveFromMeld('epees-10', 'A', toHand), isFalse);
    c.dispose();
  });

  test('après ouverture : aucune reprise vers la main (#1355)', () {
    final c = controllerWith(meldCards: meldA, opened: true);
    expect(c.canMoveFromMeld('epees-10', 'A', toHand), isFalse);
    expect(c.canTakeBack('A'), isFalse);
    expect(c.takeBackAction('A'), isNull);
    c.dispose();
  });

  test('pas de cible : aucun aperçu', () {
    final c = controllerWith(meldCards: meldA);
    expect(c.canMoveFromMeld('epees-10', 'A', null), isFalse);
    c.dispose();
  });
}
