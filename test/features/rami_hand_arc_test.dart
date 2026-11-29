import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

/// Éventail en arc de la main Rami : angles et descente des cartes.
void main() {
  test('une seule carte : pas d\'inclinaison', () {
    expect(ramiHandArcAngle(0, 1), 0);
    expect(ramiHandArcAngle(0, 0), 0);
  });

  test('la carte du milieu est droite (main impaire)', () {
    expect(ramiHandArcAngle(3, 7), closeTo(0, 1e-12));
  });

  test('l\'éventail est symétrique', () {
    for (var j = 0; j < 7; j++) {
      expect(
        ramiHandArcAngle(j, 7),
        closeTo(-ramiHandArcAngle(6 - j, 7), 1e-12),
      );
    }
  });

  test('l\'éventail couvre l\'angle total', () {
    final spread = ramiHandArcAngle(6, 7) - ramiHandArcAngle(0, 7);
    expect(spread * 180 / math.pi, closeTo(ramiHandArcDegrees, 1e-9));
  });

  test('pas de descente au centre, descente croissante vers les bords', () {
    expect(ramiHandArcDrop(0, 100), 0);
    expect(ramiHandArcDrop(ramiHandArcAngle(0, 7), 100), greaterThan(0));
    expect(
      ramiHandArcDrop(ramiHandArcAngle(0, 7), 100),
      greaterThan(ramiHandArcDrop(ramiHandArcAngle(1, 7), 100)),
    );
  });

  test('la descente maximale est celle de la carte de bord', () {
    expect(
      ramiHandArcMaxDrop(7, 100),
      closeTo(ramiHandArcDrop(ramiHandArcAngle(0, 7), 100), 1e-9),
    );
  });
}
