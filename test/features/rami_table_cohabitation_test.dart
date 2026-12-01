import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

/// Issue #1236 : les paquets s'étalent sur le tapis, à côté de la pioche et de la défausse.
void main() {
  test('sans pile, le rangement reste celui de ramiPackMelds', () {
    final sizes = [6, 6, 1, 4];
    expect(
      ramiPackMeldsAround(sizes, 40, 200, 300, RamiPileFootprint.none),
      ramiPackMelds(sizes, 40, 200),
    );
  });

  test('la pile fait descendre les paquets dans les rangées libres', () {
    final sizes = [3, 3, 3, 3];
    const pile = RamiPileFootprint(width: 60, height: 120);
    final rows = ramiPackMeldsAround(sizes, 30, 200, 300, pile);
    expect(rows, isNotNull);
    // Les rangées du haut gardent toute la largeur : elles accueillent les premiers paquets.
    expect(rows!.first, 0);
  });

  test('la pile réduit la taille des cartes du tapis', () {
    final sizes = [4, 4, 4];
    final without = ramiTableCardWidth(sizes, 240, 260, 80);
    final withPile = ramiTableCardWidth(
      sizes,
      240,
      260,
      80,
      pile: const RamiPileFootprint(width: 60, height: 120),
    );
    expect(withPile, lessThanOrEqualTo(without));
  });

  test('la hauteur de la pile : deux cartes de 1,4 × largeur et 12 px', () {
    expect(ramiPileStackHeight(10), 40);
  });
}
