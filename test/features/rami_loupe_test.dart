import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

/// Loupe au toucher : agrandissement, délai et placement dans l'écran.
void main() {
  test('loupe plus grande que la carte de la main', () {
    expect(ramiLoupeWidth(100), closeTo(160, 1e-9));
    expect(ramiLoupeScale, greaterThan(1));
  });

  test("délai d'appui court mais non nul", () {
    expect(ramiLoupeDelay.inMilliseconds, inInclusiveRange(200, 600));
  });

  test('loupe centrée au-dessus de la carte', () {
    const screen = Size(400, 800);
    final topLeft = ramiLoupeTopLeft(
      cardCentre: const Offset(200, 700),
      cardHeight: 140,
      loupeWidth: 160,
      screen: screen,
    );
    expect(topLeft.dx, closeTo(120, 1e-9));
    // Haut de la carte (700 - 70) moins l'écart et la hauteur de la loupe (224).
    expect(topLeft.dy, closeTo(700 - 70 - ramiLoupeGap - 224, 1e-9));
  });

  test("loupe ramenée dans l'écran à gauche et à droite", () {
    const screen = Size(400, 800);
    final left = ramiLoupeTopLeft(
      cardCentre: const Offset(10, 700),
      cardHeight: 140,
      loupeWidth: 160,
      screen: screen,
    );
    expect(left.dx, ramiLoupeGap);

    final right = ramiLoupeTopLeft(
      cardCentre: const Offset(395, 700),
      cardHeight: 140,
      loupeWidth: 160,
      screen: screen,
    );
    expect(
      right.dx + 160,
      lessThanOrEqualTo(screen.width - ramiLoupeGap + 1e-9),
    );
  });

  test("loupe ramenée dans l'écran en haut", () {
    const screen = Size(400, 800);
    final top = ramiLoupeTopLeft(
      cardCentre: const Offset(200, 50),
      cardHeight: 140,
      loupeWidth: 160,
      screen: screen,
    );
    expect(top.dy, ramiLoupeGap);
  });
}
