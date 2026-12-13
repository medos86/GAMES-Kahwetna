// Joker au milieu d'une suite sans trou : pose refusée. Au bout, ou dans un trou : accepté (issue joker mal placé).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(Suit suit, int rank) =>
    RamiCard(id: '${suit.name}-$rank', suit: suit, rank: rank);

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

void main() {
  final five = _c(Suit.coupes, 5);
  final six = _c(Suit.coupes, 6);
  final seven = _c(Suit.coupes, 7);
  final eight = _c(Suit.coupes, 8);

  test('5 J 6 7 : joker au milieu sans trou, refusé', () {
    expect(jokerMisplaced([five, _joker, six, seven]), isTrue);
  });

  test('5 6 J 7 : joker au milieu sans trou, refusé', () {
    expect(jokerMisplaced([five, six, _joker, seven]), isTrue);
  });

  test('J 5 6 7 : joker au bout, accepté', () {
    expect(jokerMisplaced([_joker, five, six, seven]), isFalse);
  });

  test('5 6 7 J : joker au bout, accepté', () {
    expect(jokerMisplaced([five, six, seven, _joker]), isFalse);
  });

  test('5 J 7 : joker comble le trou du 6, accepté', () {
    expect(jokerMisplaced([five, _joker, seven]), isFalse);
  });

  test('5 6 J 8 : joker comble le trou du 7, accepté', () {
    expect(jokerMisplaced([five, six, _joker, eight]), isFalse);
  });
}
