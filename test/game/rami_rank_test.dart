import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/rami_rank.dart';

// Rang final au Rami : le total le plus bas gagne, égalité = même rang.
void main() {
  test('le total le plus bas est 1er', () {
    expect(ramiRankOf([10, 20, 30, 40], 0), 1);
    expect(ramiRankOf([10, 20, 30, 40], 1), 2);
    expect(ramiRankOf([10, 20, 30, 40], 2), 3);
    expect(ramiRankOf([10, 20, 30, 40], 3), 4);
  });

  test('les égalités partagent le même rang', () {
    expect(ramiRankOf([10, 10, 30, 40], 0), 1);
    expect(ramiRankOf([10, 10, 30, 40], 1), 1);
    expect(ramiRankOf([10, 10, 30, 40], 2), 3);
  });

  test('le joueur humain peut être classé dernier', () {
    expect(ramiRankOf([95, 12, 40, 33], 0), 4);
  });
}
