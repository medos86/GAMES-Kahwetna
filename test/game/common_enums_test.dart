import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart' as chkobba;
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/ludo.dart' as ludo;
import 'package:kahwetne/game/rami.dart' as rami;

/// Types partagés (#1488) : un seul AiLevel et un seul Suit pour tous les jeux.
void main() {
  test('AiLevel et Suit sont les mêmes types vus depuis chaque jeu', () {
    const AiLevel level = chkobba.AiLevel.moyen;
    expect(ludo.AiLevel.moyen, level);
    expect(rami.AiLevel.moyen, level);
    const Suit suit = chkobba.Suit.epees;
    expect(rami.Suit.epees, suit);
  });

  test('les niveaux gardent les mêmes noms que la difficulté du menu', () {
    expect(AiLevel.values.map((l) => l.name), ['facile', 'moyen', 'difficile']);
  });

  test('les couleurs restent dans le même ordre (sérialisation)', () {
    expect(Suit.values.map((s) => s.name), [
      'deniers',
      'coupes',
      'epees',
      'batons',
    ]);
  });

  test('le tirage par défaut reste dans [0, 1[', () {
    for (var i = 0; i < 200; i++) {
      final v = defaultRandomDouble();
      expect(v, greaterThanOrEqualTo(0));
      expect(v, lessThan(1));
    }
  });
}
