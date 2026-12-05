import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('la main garde toute la largeur hors débordement (#1297)', () {
    expect(ramiHandAvailableWidth(1000, 0), 1000);
  });

  test('le débordement est retiré des deux côtés (#1416)', () {
    expect(ramiHandAvailableWidth(1000, 30), 940);
  });

  test('la largeur utile ne devient jamais négative (#1297)', () {
    expect(ramiHandAvailableWidth(20, 50), 0);
  });
}
