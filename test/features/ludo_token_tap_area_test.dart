// Zone tactile des pions Ludo : doit couvrir le pion dessiné, même petit (fix taps).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_layout.dart';

void main() {
  test('zone tactile au moins 44 dp pour un petit pion', () {
    final box = ludoTokenTapBox(20);
    expect(box.width, kLudoTokenMinTap);
    expect(box.height, kLudoTokenMinTap);
  });

  test('zone tactile suit la taille du pion quand il est grand', () {
    final box = ludoTokenTapBox(80);
    expect(box.width, 80);
    expect(box.height, closeTo(96, 0.001));
  });

  test('pion jouable capte le tap, pion non jouable le laisse passer (#2221)', () {
    expect(ludoTokenAbsorbsTaps(true), isTrue);
    expect(ludoTokenAbsorbsTaps(false), isFalse);
  });
}
