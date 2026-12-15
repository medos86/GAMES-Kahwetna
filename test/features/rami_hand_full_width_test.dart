// Issue #1783 : la main de Rami s'étale sur toute la largeur du tapis.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test(
    'la première carte touche le bord gauche, la dernière le bord droit (#1783)',
    () {
      const maxW = 400.0;
      const width = 100.0;
      for (var n = 2; n <= 14; n++) {
        final inset = ramiHandSideInset(n, width);
        final avail = ramiHandAvailableWidth(maxW, inset);
        final step = ramiHandStep(n, width, avail);
        final total = width + step * (n - 1);
        final pad = ramiHandCenterPad(inset, avail, total);
        // Bord gauche visible (carte inclinée comprise) = bord du tapis.
        expect(pad - inset, closeTo(0, 1e-6), reason: '$n cartes');
        // Bord droit visible = bord droit du tapis.
        expect(pad + total + inset, closeTo(maxW, 1e-6), reason: '$n cartes');
      }
    },
  );
}
