// Domino (#1413) : la pierre adverse en vol garde la taille d'une pierre, pas celle de toute la zone adverse.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';

void main() {
  group('dominoOpponentFlightRect', () {
    // Zone adverse : large bande (720 x 60), comme _OpponentHand avec le score.
    const zone = Rect.fromLTWH(20, 100, 720, 60);

    test('prend la taille de la pioche, centrée dans la zone adverse', () {
      const pile = Rect.fromLTWH(600, 400, 36, 54);
      final rect = dominoOpponentFlightRect(zone, pile);

      expect(rect.size, const Size(36, 54));
      expect(rect.center, zone.center);
    });

    test('n\'est jamais aussi large que la zone adverse', () {
      const pile = Rect.fromLTWH(600, 400, 36, 54);
      final rect = dominoOpponentFlightRect(zone, pile);

      expect(rect.width, lessThan(zone.width));
      expect(rect.height, lessThanOrEqualTo(zone.height));
    });

    test('sans pioche visible : proportion de la hauteur de la zone', () {
      final rect = dominoOpponentFlightRect(zone, null);

      expect(rect.height, closeTo(zone.height * 0.9, 1e-9));
      expect(rect.width, closeTo(zone.height * 0.6, 1e-9));
      expect(rect.center, zone.center);
    });
  });
}
