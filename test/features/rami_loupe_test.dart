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

  test('loupe ronde centrée au-dessus du doigt', () {
    const screen = Size(400, 800);
    final topLeft = ramiLoupeCircleTopLeft(
      finger: const Offset(200, 600),
      diameter: 160,
      screen: screen,
    );
    expect(topLeft.dx, closeTo(120, 1e-9));
    expect(topLeft.dy, closeTo(600 - ramiLoupeLift - 160, 1e-9));
  });

  test("loupe ronde ramenée dans l'écran", () {
    const screen = Size(400, 800);
    final top = ramiLoupeCircleTopLeft(
      finger: const Offset(200, 20),
      diameter: 160,
      screen: screen,
    );
    expect(top.dy, ramiLoupeGap);
    final right = ramiLoupeCircleTopLeft(
      finger: const Offset(398, 600),
      diameter: 160,
      screen: screen,
    );
    expect(right.dx + 160, lessThanOrEqualTo(400 - ramiLoupeGap + 1e-9));
  });

  test('carte sous le doigt : la plus proche en horizontal', () {
    final hand = {
      'a': const Rect.fromLTWH(0, 500, 100, 140),
      'b': const Rect.fromLTWH(60, 500, 100, 140),
      'c': const Rect.fromLTWH(200, 500, 100, 140),
    };
    expect(ramiLoupeCardAt(const Offset(20, 560), hand), 'a');
    expect(ramiLoupeCardAt(const Offset(130, 560), hand), 'b');
    expect(ramiLoupeCardAt(const Offset(250, 560), hand), 'c');
  });

  test('doigt hors de la main : aucune carte', () {
    final hand = {'a': const Rect.fromLTWH(0, 500, 100, 140)};
    expect(ramiLoupeCardAt(const Offset(50, 100), hand), isNull);
    expect(ramiLoupeCardAt(const Offset(50, 560), const {}), isNull);
  });

  test('diamètre de la loupe plus large que la carte de la main', () {
    expect(ramiLoupeDiameter(100), closeTo(260, 1e-9));
    expect(ramiLoupeDiameter(100), greaterThan(100));
  });

  test('carte au doigt : centrée dans la loupe, agrandie', () {
    final left = ramiLoupeStripLeft(
      cardCentreX: 200,
      fingerX: 200,
      circleCentreX: 200,
      cardWidth: 100,
      diameter: 260,
    );
    expect(left, closeTo(130 - 80, 1e-9));
  });

  test('carte voisine : écartée de l\'agrandissement', () {
    final base = ramiLoupeStripLeft(
      cardCentreX: 200,
      fingerX: 200,
      circleCentreX: 200,
      cardWidth: 100,
      diameter: 260,
    );
    final right = ramiLoupeStripLeft(
      cardCentreX: 250,
      fingerX: 200,
      circleCentreX: 200,
      cardWidth: 100,
      diameter: 260,
    );
    expect(right - base, closeTo(50 * ramiLoupeScale, 1e-9));
  });

  test('loupe déplacée au bord : le doigt reste à sa place dans la loupe', () {
    // Loupe ramenée à gauche de l'écran : le centre du cercle n'est pas sous le doigt.
    final left = ramiLoupeStripLeft(
      cardCentreX: 30,
      fingerX: 30,
      circleCentreX: 12 + 130,
      cardWidth: 100,
      diameter: 260,
    );
    // Doigt à 130 - 112 = 18 px du bord gauche du cercle, carte agrandie centrée dessus.
    expect(left, closeTo(130 + (30 - 142) - 80, 1e-9));
  });
}
