// Paquets liés de la main Rami (#2018) : lier, rattacher, délier, écartement serré/large.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_links.dart';

void main() {
  test('lier deux cartes les met dans le même paquet', () {
    final links = RamiHandLinks();
    links.link(['a', 'b']);
    expect(links.groups.length, 1);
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
    expect(links.sameGroup('a', 'd'), isTrue);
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

  test('une main vide ou d\'une carte a son coin à zéro', () {
    expect(ramiHandLinkedLefts([], 100, 800), [0]);
  });

  test('pas serré dans un paquet, large entre deux paquets', () {
    final lefts = ramiHandLinkedLefts([true, false], 100, 800);
    expect(lefts[1], closeTo(100 * ramiLinkTightRatio, 1e-9));
    expect(lefts[2] - lefts[1], closeTo(100 * ramiLinkLooseRatio, 1e-9));
  });

  test('un paquet serré est plus étroit que des cartes libres', () {
    final tight = ramiHandLinkedLefts([true, true], 100, 800);
    final loose = ramiHandLinkedLefts([false, false], 100, 800);
    expect(tight.last, lessThan(loose.last));
  });

  test('la main reste dans la largeur disponible', () {
    final lefts = ramiHandLinkedLefts(List.filled(19, false), 100, 500);
    expect(lefts.last + 100, closeTo(500, 1e-6));
    for (var i = 1; i < lefts.length; i++) {
      expect(lefts[i], greaterThan(lefts[i - 1]));
    }
  });

  test('retain retire les absentes et défait les paquets d\'une carte (#2377)', () {
    final links = RamiHandLinks();
    links.link(['a', 'b', 'c']);
    links.link(['d', 'e']);
    links.retain({'a', 'c', 'd'});
    expect(links.groups, [
      ['a', 'c'],
    ]);
    expect(links.membersOf('d'), ['d']);
  });
}
