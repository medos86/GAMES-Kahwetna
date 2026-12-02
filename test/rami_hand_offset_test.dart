import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('main Rami : gauche et bas (#1286)', () {
    final offset = ramiHandOffset();
    expect(offset.dx, -ramiHandLeftShift);
    expect(offset.dx, lessThan(0));
    expect(offset.dy, ramiHandOverflow + ramiHandDownShift);
  });

  test('avatar du joueur : bas seulement (#1286)', () {
    final offset = ramiMySeatOffset();
    expect(offset.dx, 0);
    expect(offset.dy, ramiMySeatDownShift);
    expect(offset.dy, greaterThan(0));
  });
}
