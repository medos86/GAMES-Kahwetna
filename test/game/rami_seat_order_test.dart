import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami_rank.dart';

void main() {
  test('trie les sièges du total le plus bas au plus haut', () {
    expect(ramiSeatOrder([45, 62, 30]), [2, 0, 1]);
  });

  test('à égalité, l\'ordre des sièges est conservé', () {
    expect(ramiSeatOrder([10, 10, 5]), [2, 0, 1]);
  });

  test('cohérent avec le rang du gagnant', () {
    final scores = [45, 62, 30];
    expect(ramiRankOf(scores, ramiSeatOrder(scores).first), 1);
  });
}
