import 'package:flutter/painting.dart' show Offset;
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

/// Issue #1076 : main du joueur plus grande. Issue #1416 : elle reste dans le tapis.
void main() {
  test('cartes de la main encore agrandies (#1076)', () {
    expect(ramiHandCardScale, greaterThanOrEqualTo(1.7));
    expect(ramiHandCardScale, lessThan(1.85));
  });

  test('la main ne déborde plus sous le tapis (#1416)', () {
    expect(ramiHandOverflow, 0);
    expect(ramiHandOffset(), Offset.zero);
  });
}
