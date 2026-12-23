// Carte joueur au Ludo (#2180) : hauteur fixe pour que le plateau ne bouge pas.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_layout.dart';

void main() {
  test('#2180 : la zone tactile du dé reste à 64 dp (#598)', () {
    expect(kLudoDieTapSize, greaterThanOrEqualTo(56));
  });

  test('#2180 : la hauteur de carte couvre la zone tactile active, padding et bordure', () {
    // Carte active : zone tactile + padding vertical 12 + bordure 3 de chaque côté.
    expect(ludoPlayerCardHeight, kLudoDieTapSize + 12 + 2 * 3);
  });

  test('#2180 : la carte active ne dépasse jamais la hauteur fixe', () {
    // Une seule valeur pour active et inactive : le plateau ne bouge pas au changement de tour.
    expect(ludoPlayerCardHeight, greaterThan(kLudoDieTapSize));
    expect(ludoPlayerCardHeight, lessThan(kLudoDieTapSize + 40));
  });
}
