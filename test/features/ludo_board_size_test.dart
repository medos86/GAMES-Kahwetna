import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_layout.dart';

void main() {
  test('la colonne des joueurs en paysage laisse plus de place au plateau (#1124)', () {
    expect(ludoSideColumnFraction, lessThan(0.42));
    expect(ludoSideColumnFraction, greaterThan(0.2));
  });
}
