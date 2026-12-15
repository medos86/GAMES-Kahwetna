// Issue #1800 : la main Rami déborde du padding du tapis, sans franchir la bordure.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('le débordement latéral correspond au padding du tapis (#1800)', () {
    expect(ramiHandSideBleed, ramiFeltPadding);
  });
}
