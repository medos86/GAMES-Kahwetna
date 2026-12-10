// La main du joueur ne défile pas ; elle peut déborder d'une carte au plus (#922, #1249).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('la main déborde de une carte au plus, sans défiler (#922, #1249)', () {
    for (var n = 1; n <= 25; n++) {
      final step = ramiHandStep(n, 100, 400);
      final total = n == 0 ? 0.0 : 100 + step * (n - 1);
      expect(total, lessThanOrEqualTo(400 + 100 + 1e-9), reason: '$n cartes');
    }
  });

  test('pas jamais négatif', () {
    expect(ramiHandStep(40, 100, 300), greaterThanOrEqualTo(0));
  });
}
