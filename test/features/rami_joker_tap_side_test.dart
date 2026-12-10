// Tap sur un paquet : le joker va à gauche ou à droite selon la moitié touchée (issue #1327).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_controller.dart';

void main() {
  test('tap dans la moitié gauche : joker à gauche', () {
    expect(ramiLayOffRight(10, 200), isFalse);
  });

  test('tap dans la moitié droite : joker à droite', () {
    expect(ramiLayOffRight(150, 200), isTrue);
  });

  test('tap au centre : à gauche', () {
    expect(ramiLayOffRight(100, 200), isFalse);
  });
}
