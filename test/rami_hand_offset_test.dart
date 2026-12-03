import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('main Rami : centrée horizontalement, décalée seulement vers le bas', () {
    final offset = ramiHandOffset();
    expect(offset.dx, 0);
    expect(offset.dx, -ramiHandLeftShift);
    expect(offset.dy, ramiHandOverflow + ramiHandDownShift);
  });

  test('avatar du joueur : bas seulement (#1286)', () {
    final offset = ramiMySeatOffset();
    expect(offset.dx, 0);
    expect(offset.dy, ramiMySeatDownShift);
    expect(offset.dy, greaterThan(0));
  });
}
