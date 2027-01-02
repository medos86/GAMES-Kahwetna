// Liens de la main Rami côté contrôleur (#2018) : lier la sélection, défaire, trier.
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/game/rami.dart' as rules;

rules.RamiCard c0(String id) =>
    rules.RamiCard(id: id, suit: rules.Suit.epees, rank: 5);

rules.RamiCard cr(String id, int rank) =>
    rules.RamiCard(id: id, suit: rules.Suit.epees, rank: rank);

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
      expect(c.canUnlinkSelected, isTrue);
      c.tap('a');
      c.unlinkSelected();
      expect(c.links.isEmpty, isTrue);
      c.dispose();
    });
  });

  test('trier ne touche que les cartes libres, les paquets liés restent', () {
    fakeAsync((async) {
      final hand = [cr('p', 13), cr('q', 4), cr('r', 2), cr('s', 9)];
      final c = controllerWith(hand);
      c.tap('p');
      c.tap('s');
      c.linkSelected();
      c.sortBy(RamiSortMode.rank);
      expect([for (final card in c.displayed) card.id], ['p', 's', 'r', 'q']);
      expect(c.links.sameGroup('p', 's'), isTrue);
      c.dispose();
    });
  });

  test('toucher une carte liée sélectionne tout le paquet', () {
    fakeAsync((async) {
      final c = controllerWith([c0('a'), c0('b'), c0('c')]);
      c.tap('a');
      c.tap('b');
      c.linkSelected();
      c.tap('c');
      c.tap('b');
      expect(c.selected.toSet(), {'c', 'a', 'b'});
      c.tap('a');
      expect(c.selected, ['c']);
      c.dispose();
    });
  });

  test('lier range le paquet à gauche de la main', () {
    fakeAsync((async) {
      final c = controllerWith([c0('a'), c0('b'), c0('c'), c0('d')]);
      c.tap('c');
      c.tap('d');
      c.linkSelected();
      expect([for (final card in c.displayed) card.id], ['c', 'd', 'a', 'b']);
      c.dispose();
    });
  });

  test('lier sans sélection lie les combinaisons, à gauche de la main', () {
    fakeAsync((async) {
      final c = controllerWith([
        cr('x', 9),
        cr('a', 5),
        cr('b', 6),
        cr('c', 7),
        cr('y', 2),
      ]);
      expect(c.canLinkSelected, isTrue);
      c.linkSelected();
      expect(c.links.sameGroup('a', 'b'), isTrue);
      expect(c.links.sameGroup('b', 'c'), isTrue);
      final ids = [for (final card in c.displayed) card.id];
      expect(ids.take(3).toSet(), {'a', 'b', 'c'});
      c.dispose();
    });
  });

  test('délier sans sélection défait tous les paquets', () {
    fakeAsync((async) {
      final c = controllerWith([c0('a'), c0('b'), c0('c')]);
      c.tap('a');
      c.tap('b');
      c.linkSelected();
      expect(c.canUnlinkSelected, isTrue);
      c.unlinkSelected();
      expect(c.links.isEmpty, isTrue);
      expect(c.canUnlinkSelected, isFalse);
      c.dispose();
    });
  });

  test('une carte sortie de la main perd son lien (#2377)', () {
    fakeAsync((async) {
      const joker = rules.RamiCard(id: 'joker-0', suit: null, rank: 0);
      final c = controllerWith([joker, c0('a'), c0('b')]);
      c.tap('joker-0');
      c.tap('a');
      c.linkSelected();
      c.discardOne('a');
      expect(c.hand.any((card) => card.id == 'a'), isFalse);
      expect(c.links.isEmpty, isTrue);
      c.dispose();
    });
  });
}
