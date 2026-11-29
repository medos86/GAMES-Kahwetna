import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

/// Issue #1076 : main du joueur plus grande, qui peut dépasser la bordure noire du tapis
/// sans jamais atteindre la zone de la publicité.
void main() {
  test('cartes de la main encore agrandies (#1076)', () {
    expect(ramiHandCardScale, greaterThanOrEqualTo(1.7));
    expect(ramiHandCardScale, lessThan(1.85));
  });

  test('débordement strictement positif (#1076)', () {
    expect(ramiHandOverflow, greaterThan(0));
  });

  test('débordement borné : la main reste au-dessus du bord extérieur (#1076)', () {
    const outerEdge = ramiFeltPadding + ramiFrameWidth + ramiHandRowBottomGap;
    // La carte finit au plus à 2 px sous le bord de la bordure, sans toucher la pub.
    expect(ramiHandOverflow, lessThanOrEqualTo(outerEdge));
  });

  test('la main dépasse la bordure noire (#1076)', () {
    // Sans débordement, le bas de la carte reste sous le bord intérieur de la bordure.
    const cardBottomInside = ramiFeltPadding + ramiHandRowBottomGap;
    expect(ramiHandOverflow, greaterThan(cardBottomInside - ramiFrameWidth));
  });
}
