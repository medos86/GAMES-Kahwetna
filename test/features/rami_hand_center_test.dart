// Issue #1416 : la main de rami est centrée et ne dépasse jamais le tapis.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test(
    'la main reste dans la largeur du tapis, inclinaison comprise (#1416)',
    () {
      const maxW = 400.0;
      const width = 100.0;
      for (var n = 1; n <= 25; n++) {
        final inset = ramiHandSideInset(n, width);
        final avail = ramiHandAvailableWidth(maxW, inset);
        final step = ramiHandStep(n, width, avail);
        final total = width + step * (n - 1);
        final pad = ramiHandCenterPad(inset, avail, total);
        expect(pad - inset, greaterThanOrEqualTo(-1e-9), reason: '$n cartes');
        expect(
          pad + total + inset,
          lessThanOrEqualTo(maxW + 1e-9),
          reason: '$n cartes',
        );
      }
    },
  );

  test('une seule carte est centrée (#1416)', () {
    const maxW = 300.0;
    const width = 80.0;
    final inset = ramiHandSideInset(1, width);
    final avail = ramiHandAvailableWidth(maxW, inset);
    final pad = ramiHandCenterPad(inset, avail, width);
    expect(pad + width / 2, closeTo(maxW / 2, 1e-6));
  });
}
