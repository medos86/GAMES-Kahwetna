// Fond de l'écran niveau (#1927) : deux couleurs proches, celles du bouton du jeu.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';

int _maxChannelDiff(int a, int b) {
  int channel(int shift) =>
      (((a >> shift) & 0xFF) - ((b >> shift) & 0xFF)).abs();
  return [channel(16), channel(8), channel(0)].reduce((x, y) => x > y ? x : y);
}

void main() {
  for (final game in gameEntries) {
    test('${game.name} : fond niveau = couleurs du bouton', () {
      expect(levelBackgroundColors(game), [game.gradientFrom, game.gradientTo]);
    });

    test('${game.name} : deux couleurs proches pour le dégradé', () {
      final from = game.gradientFrom.toARGB32();
      final to = game.gradientTo.toARGB32();
      expect(_maxChannelDiff(from, to), lessThanOrEqualTo(80));
    });
  }
}
