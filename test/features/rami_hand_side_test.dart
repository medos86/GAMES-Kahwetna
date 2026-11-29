// Carte la plus à gauche de la main du Rami (issue #1164) : inclinée, elle déborde de sa case ;
// la main doit réserver ce débordement pour rester entièrement à l'écran.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('une seule carte ne déborde pas', () {
    expect(ramiHandSideInset(1, 100), 0);
  });

  test('une main de 7 cartes réserve un débordement positif', () {
    expect(ramiHandSideInset(7, 100), greaterThan(0));
    expect(ramiHandSideInset(7, 100), lessThan(100));
  });

  test('le coin haut-gauche de la carte la plus à gauche reste dans la main', () {
    const w = 100.0;
    const n = 7;
    final inset = ramiHandSideInset(n, w);
    final angle = ramiHandArcAngle(0, n);
    final h = w * 1.4;
    // Coin haut-gauche relatif au pivot (bas-centre), après rotation.
    final cornerX = -w / 2 * math.cos(angle) + h * math.sin(angle);
    // Position du coin dans la main, pad = inset et carte centrée sur son pas.
    final left = inset + w / 2 + cornerX;
    expect(left, greaterThanOrEqualTo(-1e-6));
  });
}
