import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Sauvegarde Chkobba abîmée (#1487) : le chargement échoue franchement,
/// sans produire d'état partiel que le jeu utiliserait ensuite.
void main() {
  test('un JSON vide ne produit pas d\'état', () {
    expect(
      () => ChkobbaState.fromJson(const <String, dynamic>{}),
      throwsA(isA<TypeError>()),
    );
  });

  test('un nom de joueur inconnu est refusé', () {
    expect(
      () => playerFromJson('robot'),
      throwsA(isA<ArgumentError>()),
    );
  });
}
