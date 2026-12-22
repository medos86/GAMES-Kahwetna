// Zone tactile du dé Ludo : doit couvrir le dé pendant son oscillation (fix taps).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_parts/ludo_die.dart';

void main() {
  test('la zone tactile couvre le dé qui grossit de 14 %', () {
    const dieSize = 52.0;
    expect(kLudoDieTapSize, greaterThanOrEqualTo(dieSize * 1.14));
  });
}
