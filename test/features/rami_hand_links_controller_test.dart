// Liens de la main Rami côté contrôleur (#2018) : lier la sélection, défaire, trier.
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/rami.dart' as rules;

rules.RamiCard c0(String id) =>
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
  test('lier la sélection la regroupe et vide la sélection', () {
    fakeAsync((async) {
      final c = controllerWith([c0('a'), c0('b'), c0('c')]);
      expect(c.canLinkSelected, isFalse);
      c.tap('a');
      expect(c.canLinkSelected, isFalse);
      c.tap('b');
      expect(c.canLinkSelected, isTrue);
      c.linkSelected();
      expect(c.links.sameGroup('a', 'b'), isTrue);
      expect(c.selected, isEmpty);
      c.dispose();
    });
  });

  test('rattacher une nouvelle carte au paquet lié', () {
    fakeAsync((async) {
      final c = controllerWith([c0('a'), c0('b'), c0('c')]);
      c.tap('a');
      c.tap('b');
      c.linkSelected();
      c.tap('c');
      c.tap('a');
      c.linkSelected();
      expect(c.links.groups.length, 1);
      expect(c.links.sameGroup('b', 'c'), isTrue);
      c.dispose();
    });
  });

  test('délier défait le paquet de la carte sélectionnée', () {
    fakeAsync((async) {
      final c = controllerWith([c0('a'), c0('b'), c0('c')]);
      c.tap('a');
      c.tap('b');
      c.linkSelected();
      expect(c.canUnlinkSelected, isFalse);
      c.tap('a');
      expect(c.canUnlinkSelected, isTrue);
      c.unlinkSelected();
      expect(c.links.isEmpty, isTrue);
      c.dispose();
    });
  });

  test('trier la main défait les liens', () {
    fakeAsync((async) {
      final c = controllerWith([c0('a'), c0('b'), c0('c')]);
      c.tap('a');
      c.tap('b');
      c.linkSelected();
      c.sortBy(RamiSortMode.rank);
      expect(c.links.isEmpty, isTrue);
      c.dispose();
    });
  });
}
