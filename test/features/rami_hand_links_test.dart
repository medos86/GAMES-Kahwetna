// Paquets liés de la main Rami (#2018) : lier, rattacher, délier, et écartement serré/large.
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';
import 'package:kahwetne/features/rami/rami_hand_links.dart';
import 'package:kahwetne/game/rami.dart' as rules;


rules.RamiCard card(rules.Suit suit, int rank, String id) =>
    rules.RamiCard(id: id, suit: suit, rank: rank);

RamiController controllerWith(List<rules.RamiCard> hand) {
  final base = rules.dealRound([0, 0, 0, 0], 3, 1, 100, () => 0.0);
  final state = base.copyWith(
    phase: rules.RamiPhase.play,
    turn: 0,
    staged: const [],
    opened: [false, false, false, false],
    lastOpening: 0,
    firstTour: false,
    hands: [
      hand,
      for (final seat in [1, 2, 3]) base.hands[seat],
    ],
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
  group('RamiHandLinks', () {
    test('lier deux cartes les met dans le même paquet', () {
      final links = RamiHandLinks();
      links.link(['a', 'b']);
      expect(links.groups, [
        ['a', 'b'],
      ]);
      expect(links.sameGroup('a', 'b'), isTrue);
      expect(links.groupIndexOf('c'), isNull);
    });

    test('une seule carte ne forme pas de paquet', () {
      final links = RamiHandLinks();
      links.link(['a']);
      expect(links.isEmpty, isTrue);
    });

    test('rattacher une carte libre à un paquet lié le rejoint', () {
      final links = RamiHandLinks();
      links.link(['a', 'b']);
      links.link(['c', 'a']);
      expect(links.groups.length, 1);
      expect(links.sameGroup('b', 'c'), isTrue);
    });

    test('lier deux paquets les fusionne', () {
      final links = RamiHandLinks();
      links.link(['a', 'b']);
      links.link(['c', 'd']);
      links.link(['b', 'c']);
      expect(links.groups.length, 1);
      expect(links.groups.first.toSet(), {'a', 'b', 'c', 'd'});
    });

    test('délier retire tout le paquet de la carte', () {
      final links = RamiHandLinks();
      links.link(['a', 'b', 'c']);
      links.link(['x', 'y']);
      links.unlink('b');
      expect(links.groupIndexOf('a'), isNull);
      expect(links.groupIndexOf('c'), isNull);
      expect(links.sameGroup('x', 'y'), isTrue);
    });

    test('délier une carte libre ne change rien', () {
      final links = RamiHandLinks();
      links.link(['a', 'b']);
      links.unlink('z');
      expect(links.groups.length, 1);
    });

    test('clear retire tous les liens', () {
      final links = RamiHandLinks();
      links.link(['a', 'b']);
      links.clear();
      expect(links.isEmpty, isTrue);
    });

    test('les groupes exposés ne sont pas modifiables de l\'extérieur', () {
      final links = RamiHandLinks();
      links.link(['a', 'b']);
      expect(() => links.groups.first.add('z'), throwsUnsupportedError);
    });
  });

  group('ramiHandLinkedLefts', () {
    test('une main vide ou d\'une carte a son coin à zéro', () {
      expect(ramiHandLinkedLefts([], 100, 800), [0]);
    });

    test('pas serré dans un paquet, large entre deux paquets', () {
      final lefts = ramiHandLinkedLefts([true, false], 100, 800);
      expect(lefts[1], closeTo(100 * ramiLinkTightRatio, 1e-9));
      expect(
        lefts[2] - lefts[1],
        closeTo(100 * ramiLinkLooseRatio, 1e-9),
      );
    });

    test('un paquet serré est plus étroit que des cartes libres', () {
      final tight = ramiHandLinkedLefts([true, true], 100, 800);
      final loose = ramiHandLinkedLefts([false, false], 100, 800);
      expect(tight.last, lessThan(loose.last));
    });

    test('la main reste dans la largeur disponible', () {
      final lefts = ramiHandLinkedLefts(
        List.filled(19, false),
        100,
        500,
      );
      expect(lefts.last + 100, closeTo(500, 1e-6));
      for (var i = 1; i < lefts.length; i++) {
        expect(lefts[i], greaterThan(lefts[i - 1]));
      }
    });
  });

  group('RamiController et les liens', () {
    rules.RamiCard c0(String id) => card(rules.Suit.epees, 5, id);

    test('lier la sélection la regroupe et vide la sélection', () {
      fakeAsync((async) {
        final c = controllerWith([
          c0('a'),
          c0('b'),
          c0('c'),
          c0('d'),
        ]);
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
        final c = controllerWith([
          c0('a'),
          c0('b'),
          c0('c'),
        ]);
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
        final c = controllerWith([
          c0('a'),
          c0('b'),
          c0('c'),
        ]);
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
        final c = controllerWith([
          c0('a'),
          c0('b'),
          c0('c'),
        ]);
        c.tap('a');
        c.tap('b');
        c.linkSelected();
        c.sortBy(RamiSortMode.rank);
        expect(c.links.isEmpty, isTrue);
        c.dispose();
      });
    });
  });
}
