// Main Rami (#1408) : collée au bord droit du tapis, et détection du glisser sur les cartes
// inclinées.
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  group('main alignée à droite', () {
    test('la dernière carte touche toujours le bord droit du tapis', () {
      const maxW = 400.0;
      const width = 100.0;
      for (var n = 1; n <= 25; n++) {
        final inset = ramiHandSideInset(n, width);
        final avail = ramiHandAvailableWidth(maxW, inset);
        final step = ramiHandStep(n, width, avail);
        final total = n == 0 ? 0.0 : width + step * (n - 1);
        final pad = ramiHandRightPad(inset, avail, total);
        expect(pad, greaterThanOrEqualTo(0), reason: '$n cartes');
        expect(pad + total, closeTo(maxW, 1e-9), reason: '$n cartes');
      }
    });

    test('la main reste dans le tapis, décalage positif', () {
      const maxW = 300.0;
      const width = 80.0;
      final inset = ramiHandSideInset(3, width);
      final avail = ramiHandAvailableWidth(maxW, inset);
      final total = width + ramiHandStep(3, width, avail) * 2;
      final pad = ramiHandRightPad(inset, avail, total);
      expect(pad, greaterThanOrEqualTo(inset));
      expect(pad + total, closeTo(maxW, 1e-9));
    });
  });

  group('boîte de détection du glisser', () {
    test('une carte droite garde exactement sa case', () {
      final rect = ramiBoundingRect(const [
        Offset(0, 0),
        Offset(100, 0),
        Offset(0, 140),
        Offset(100, 140),
      ]);
      expect(rect, Rect.fromLTWH(0, 0, 100, 140));
    });

    test('une carte inclinée déborde de sa case (coins transformés)', () {
      // Carte 100 × 140 tournée de 0,35 rad autour de son bas-centre.
      const angle = 0.35;
      const pivot = Offset(50, 140);
      Offset rotate(Offset p) {
        final dx = p.dx - pivot.dx;
        final dy = p.dy - pivot.dy;
        return Offset(
          pivot.dx + dx * math.cos(angle) - dy * math.sin(angle),
          pivot.dy + dx * math.sin(angle) + dy * math.cos(angle),
        );
      }

      final rect = ramiBoundingRect([
        rotate(Offset.zero),
        rotate(const Offset(100, 0)),
        rotate(const Offset(0, 140)),
        rotate(const Offset(100, 140)),
      ]);
      expect(rect.width, greaterThan(100));
      expect(rect.left, lessThanOrEqualTo(rotate(Offset.zero).dx));
      expect(rect.top, lessThanOrEqualTo(rotate(Offset.zero).dy));
    });

    test('un seul point donne une boîte vide à ce point', () {
      final rect = ramiBoundingRect(const [Offset(10, 5)]);
      expect(rect.left, 10);
      expect(rect.top, 5);
      expect(rect.width, 0);
    });
  });
}
