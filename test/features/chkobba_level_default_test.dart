import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/game/chkobba.dart';

// Issue #1175 : l'IA joue toujours au niveau difficile, quelle que soit la difficulté passée.
void main() {
  test('chkobbaLevelFor renvoie difficile pour toute difficulté', () {
    for (final d in Difficulty.values) {
      expect(chkobbaLevelFor(d), ChkobbaAiLevel.difficile);
    }
  });
}
