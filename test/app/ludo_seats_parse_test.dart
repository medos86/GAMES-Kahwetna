// Places Ludo au total (2 à 4) lues dans l'URL de lancement.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/app/game_routes.dart';

void main() {
  test('sans paramètre : 4 places', () {
    expect(parseSeats(null), 4);
  });

  test('2 et 3 places acceptées', () {
    expect(parseSeats('2'), 2);
    expect(parseSeats('3'), 3);
  });

  test('valeur hors bornes ramenée entre 2 et 4', () {
    expect(parseSeats('1'), 2);
    expect(parseSeats('9'), 4);
  });
}
