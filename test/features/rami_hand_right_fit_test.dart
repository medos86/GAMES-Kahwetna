// La main Rami, inclinée en arc, ne doit jamais dépasser à droite (ni à gauche) de sa largeur.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('la main rentre dans la largeur, inclinaison comprise', () {
    const maxW = 400.0;
    const width = 100.0;
    for (var n = 1; n <= 25; n++) {
      final inset = ramiHandSideInset(n, width);
      final avail = maxW - 2 * inset;
      final step = ramiHandStep(n, width, avail);
      final total = n == 0 ? 0.0 : width + step * (n - 1);
      expect(
        total + 2 * inset,
        lessThanOrEqualTo(maxW + 1e-9),
        reason: '$n cartes',
      );
    }
  });
}
