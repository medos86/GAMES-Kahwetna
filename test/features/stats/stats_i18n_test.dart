import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';

// Textes des statistiques et du menu d'accueil (issue #1849, lot 2) : ils passent
// par i18n et suivent la langue courante.
void main() {
  tearDown(() => appLanguage.value = AppLanguage.fr);

  test("les séries de victoires s'accordent dans chaque langue", () {
    appLanguage.value = AppLanguage.fr;
    expect(tf('statsStreakWin', {'n': '1'}), '1 victoire');
    expect(tf('statsStreakWins', {'n': '3'}), '3 victoires');
    appLanguage.value = AppLanguage.en;
    expect(tf('statsStreakWin', {'n': '1'}), '1 win');
    expect(tf('statsStreakWins', {'n': '3'}), '3 wins');
  });

  test("la légende d'activité reçoit semaines et total", () {
    appLanguage.value = AppLanguage.fr;
    expect(
      tf('statsActivityCaption', {'weeks': '12', 'total': '5'}),
      'Activité sur 12 semaines : 5 parties',
    );
    appLanguage.value = AppLanguage.en;
    expect(
      tf('statsActivityCaption', {'weeks': '12', 'total': '5'}),
      'Activity over 12 weeks: 5 games',
    );
  });

  test('aucun libellé français en dur dans les écrans migrés', () {
    const files = [
      'lib/features/stats/game_stats_screen.dart',
      'lib/features/stats/widgets/activity_heatmap.dart',
      'lib/features/menu/main_menu/game_carousel.dart',
      'lib/features/menu/main_menu/menu_header.dart',
    ];
    final literal = RegExp(
      r"'[^'\n]*(Retour|Tout|Parties|Résumé|Victoire|Défaite|Jeu précédent|Jeu suivant|Statistiques|Amis|Activité)[^'\n]*'",
    );
    for (final path in files) {
      for (final line in File(path).readAsLinesSync()) {
        if (line.trimLeft().startsWith('//')) continue;
        expect(literal.hasMatch(line), isFalse, reason: '$path : $line');
      }
    }
  });
}
