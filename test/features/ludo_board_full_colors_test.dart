import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/ludo_controller.dart';
import 'package:kahwetne/game/ludo.dart';

/// Issue #2178 : le plateau garde ses 4 couleurs quel que soit le nombre de joueurs.
void main() {
  test('le plateau affiche toujours les 4 couleurs', () {
    expect(ludoBoardColors(), LudoColor.values);
    expect(ludoBoardColors().length, 4);
  });
}
