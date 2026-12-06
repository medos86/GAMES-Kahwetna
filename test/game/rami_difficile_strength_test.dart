import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami.dart';

void main() {
  test('le niveau difficile évalue plus de défausses que le minimum', () {
    expect(ramiMcCandidates, greaterThanOrEqualTo(6));
  });

  test('le niveau difficile fait assez de simulations par défausse', () {
    expect(ramiMcRollouts, greaterThanOrEqualTo(16));
  });
}
