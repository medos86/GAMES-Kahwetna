// Cartes de la main du Rami plus grandes (issue #1165) : le facteur d'agrandissement augmente.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('cartes de la main agrandies, sans dépasser 1.85', () {
    expect(ramiHandCardScale, allOf(greaterThan(1.7), lessThan(1.85)));
  });
}
