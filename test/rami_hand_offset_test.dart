import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';

void main() {
  test('main Rami : aucun décalage, elle reste dans le tapis (#1416)', () {
    final offset = ramiHandOffset();
    expect(offset.dx, 0);
    expect(offset.dy, 0);
    expect(ramiHandOverflow, 0);
    expect(ramiHandDownShift, 0);
  });

  test('avatar du joueur : bas seulement (#1286)', () {
    final offset = ramiMySeatOffset();
    expect(offset.dx, 0);
    expect(offset.dy, ramiMySeatDownShift);
    expect(offset.dy, greaterThan(0));
  });

  test('slot avatar : hauteur fixe, couvre l\'avatar agrandi (#1541)', () {
    expect(
      ramiMySeatSlotHeight,
      greaterThanOrEqualTo(ramiMySeatActiveAvatarSize + 6),
    );
    expect(ramiMySeatActiveAvatarSize, greaterThan(ramiMySeatBaseAvatarSize));
  });
}
