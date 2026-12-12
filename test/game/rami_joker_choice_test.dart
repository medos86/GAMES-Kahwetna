// Choix de la place réelle du joker quand il peut aller à gauche ou à droite (issue #1687).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(Suit suit, int rank) =>
    RamiCard(id: '${suit.name}-$rank', suit: suit, rank: rank);

const _joker = RamiCard(id: 'joker-0', suit: null, rank: 0);

void main() {
  test('suite 5-6-7 : le joker peut valoir 4 ou 8, deux options', () {
    final cards = [_c(Suit.coupes, 5), _c(Suit.coupes, 6), _c(Suit.coupes, 7)];
    final options = jokerPositionChoices(cards, _joker);
    expect(options, [
      [4],
      [8],
    ]);
  });

  test('suite As-2-3 : le joker ne peut valoir que 4, une seule option', () {
    final cards = [_c(Suit.coupes, 1), _c(Suit.coupes, 2), _c(Suit.coupes, 3)];
    final options = jokerPositionChoices(cards, _joker);
    expect(options, [
      [4],
    ]);
  });
}
