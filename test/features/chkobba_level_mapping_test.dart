import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';
import 'package:kahwetne/game/chkobba.dart';

// Issue #1648 : l'IA joue au niveau choisi (révise #1175).
void main() {
  test('chaque difficulté donne le niveau IA de même nom', () {
    expect(chkobbaLevelFor(Difficulty.facile), AiLevel.facile);
    expect(chkobbaLevelFor(Difficulty.moyen), AiLevel.moyen);
    expect(chkobbaLevelFor(Difficulty.difficile), AiLevel.difficile);
  });
}
