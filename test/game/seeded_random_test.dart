import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/seeded_random.dart';

List<double> draws(int seed, [List<int> salt = const []]) {
  final random = seededRandom(seed, salt);
  return [for (var i = 0; i < 50; i++) random()];
}

void main() {
  test('la suite ne dépend que de la graine et du sel', () {
    expect(draws(7, [1, 0]), draws(7, [1, 0]));
    expect(draws(7, [1, 0]), isNot(draws(7, [2, 0])));
    expect(draws(7), isNot(draws(8)));
    expect(draws(1 << 40), isNot(draws(0)));
  });

  test('les tirages restent dans [0, 1[', () {
    final values = draws(123456789);
    expect(values.every((v) => v >= 0 && v < 1), isTrue);
    expect(values.toSet(), hasLength(values.length));
  });
}
