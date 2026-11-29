// Cartes de la main du Rami plus grandes (issue #1165) : le facteur d'agrandissement augmente.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('les cartes de la main sont agrandies au-delà de l\'ancien facteur 1.7', () {
    expect(ramiHandCardScale, greaterThan(1.7));
  });
}
