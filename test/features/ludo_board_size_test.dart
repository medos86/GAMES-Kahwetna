import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_layout.dart';

void main() {
  test('colonne joueurs plus étroite pour agrandir le plateau', () {
    expect(ludoSideColumnFraction, lessThan(0.42));
    expect(ludoSideColumnFraction, greaterThan(0.2));
  });
}
