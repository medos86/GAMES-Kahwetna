// Calibration des niveaux IA Domino (issue #1862) : 1 000 parties par niveau, en mesure seule.
// Lancé par le workflow « Calibration IA » (matrice Domino), pas à chaque push.
// Lancement manuel : flutter test calibration/domino_win_rate_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/common.dart';

import '../test/game/domino_sim.dart';

const _games = 1000;

void main() {
  group('Domino : taux de victoire des niveaux IA (issue #1862)', () {
    final targets = {
      AiLevel.facile: 0.30,
      AiLevel.difficile: 0.70,
    };

    for (final entry in targets.entries) {
      final level = entry.key;
      final pct = (entry.value * 100).round();
      test('niveau ${level.name} : mesure contre moyen', () {
        final rate = dominoWinRate(level, games: _games);
        final measured = (rate * 100).toStringAsFixed(1);
        print(
          'Domino ${level.name} : $measured % sur $_games parties (cible $pct %)',
        );
      });
    }
  });
}
