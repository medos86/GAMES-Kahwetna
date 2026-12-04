// Bouton Annuler caché une fois la mise min atteinte (#1374).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/rami.dart' as rules;

rules.RamiCard card(rules.RamiSuit suit, int rank, String id) =>
    rules.RamiCard(id: id, suit: suit, rank: rank);

RamiController controllerWith({
  required List<rules.RamiCard> hand,
  required List<List<rules.RamiCard>> staged,
  required bool opened,
}) {
  final base = rules.dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  final state = base.copyWith(
    phase: rules.RamiPhase.play,
    turn: 0,
    staged: staged,
    opened: [opened, false, false, false],
    lastOpening: 0,
    firstTour: false,
    hands: [
      hand,
      for (final seat in [1, 2, 3]) base.hands[seat],
    ],
  );
  final c = RamiController(
    targetScore: 100,
    difficulty: rules.RamiAiLevel.facile,
    random: () => 0.0,
  );
  c.applySnapshot(state.toJson());
  return c;
}

void main() {
  final kings = [
    card(rules.RamiSuit.epees, 13, 'ks'),
    card(rules.RamiSuit.coupes, 13, 'kh'),
    card(rules.RamiSuit.batons, 13, 'kc'),
  ];
  final extra = card(rules.RamiSuit.deniers, 2, 'x');
  final filler = card(rules.RamiSuit.deniers, 9, 'f');

  test('sous la mise min : Annuler visible', () {
    final c = controllerWith(
      hand: [extra, filler],
      staged: [kings],
      opened: false,
    );
    expect(c.canCancel, isTrue);
    c.dispose();
  });

  test('ouvert : Annuler caché même avec des poses restantes', () {
    final c = controllerWith(
      hand: [extra, filler],
      staged: [kings],
      opened: true,
    );
    expect(c.canCancel, isFalse);
    c.dispose();
  });

  test('total >= mise min : Annuler caché avant ouverture', () {
    final run = [
      for (var rank = 8; rank <= 13; rank++)
        card(rules.RamiSuit.epees, rank, 'r$rank'),
    ];
    final c = controllerWith(
      hand: [extra, filler],
      staged: [run],
      opened: false,
    );
    expect(c.canCancel, isFalse);
    c.dispose();
  });
}
