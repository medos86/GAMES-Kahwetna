// Carte joueur au Ludo (#2180) : hauteur fixe pour que le plateau ne bouge pas.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_layout.dart';

void main() {
  test('#2180 : hauteur = zone tactile 64 + padding 12 + bordure 2x3', () {
    expect(ludoPlayerCardHeight, 64 + 12 + 2 * 3);
  });

  test('#2180 : hauteur fixe au-dessus de la zone tactile', () {
    expect(ludoPlayerCardHeight, greaterThan(64));
  });
}
