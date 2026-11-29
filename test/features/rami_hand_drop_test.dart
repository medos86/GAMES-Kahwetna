// Relâcher une carte au fond de la main du Rami (issue #1170) : la carte glissée ne se vise
// jamais elle-même, et un relâchement après la dernière carte la met en fin de main.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('hors de toute carte, la cible est la dernière carte de la main', () {
    expect(ramiHandFallbackId(['a', 'b', 'c'], null), 'c');
  });

  test('la carte glissée est exclue de la cible', () {
    expect(ramiHandFallbackId(['a', 'b', 'c'], 'c'), 'b');
  });

  test('main vide ou seulement la carte glissée : pas de cible', () {
    expect(ramiHandFallbackId([], null), isNull);
    expect(ramiHandFallbackId(['a'], 'a'), isNull);
  });
}
