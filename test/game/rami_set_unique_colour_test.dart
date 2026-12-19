import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

RamiCard _c(Suit suit, int rank) =>
    RamiCard(id: '${suit.name}-$rank', suit: suit, rank: rank);

void main() {
  test('brelan : la carte rouge unique passe à droite', () {
    final cards = [
      _c(Suit.epees, 9),
      _c(Suit.batons, 9),
      _c(Suit.deniers, 9),
    ];
    final arranged = arrangeMeld(cards);
    expect(arranged.last.suit, Suit.deniers);
    expect(arranged.length, 3);
  });

  test('brelan : la carte noire unique passe à droite', () {
    final cards = [
      _c(Suit.deniers, 4),
      _c(Suit.coupes, 4),
      _c(Suit.epees, 4),
    ];
    final arranged = arrangeMeld(cards);
    expect(arranged.last.suit, Suit.epees);
  });

  test('brelan sans couleur unique : ordre inchangé', () {
    final cards = [
      _c(Suit.epees, 2),
      _c(Suit.batons, 2),
      _c(Suit.deniers, 2),
      _c(Suit.coupes, 2),
    ];
    expect(arrangeMeld(cards), cards);
  });

  test('brelan avec joker : ordre inchangé', () {
    const joker = RamiCard(id: 'joker-0', suit: null, rank: 0);
    final cards = [
      _c(Suit.epees, 9),
      _c(Suit.batons, 9),
      _c(Suit.deniers, 9),
      joker,
    ];
    expect(arrangeMeld(cards), cards);
  });
}
