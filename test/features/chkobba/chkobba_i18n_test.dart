import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';

// Règles de la Chkobba, statut de la partie en ligne et indice de la main
// (issue #1849, lot 4) : ils passent par i18n et suivent la langue courante.
void main() {
  tearDown(() => appLanguage.value = AppLanguage.fr);

  test('les règles existent dans les trois langues', () {
    for (final lang in AppLanguage.values) {
      appLanguage.value = lang;
      expect(t('chkRuleGoalTitle'), isNotEmpty);
      expect(t('chkRulePts5'), isNotEmpty);
      expect(t('chkRuleValues'), isNotEmpty);
    }
  });

  test('le statut en ligne et l\'indice de somme changent avec la langue', () {
    appLanguage.value = AppLanguage.fr;
    expect(t('chkOnlineYourTurn'), 'À vous de jouer');
    expect(tf('chkManualHintSum', {'sum': '7'}), 'Somme 7');
    appLanguage.value = AppLanguage.en;
    expect(t('chkOnlineYourTurn'), 'Your turn to play');
    expect(tf('chkManualHintSum', {'sum': '7'}), 'Sum 7');
  });

  test('aucun texte français en dur dans les fichiers migrés', () {
    const files = [
      'lib/features/chkobba/chkobba_rules_screen.dart',
      'lib/features/chkobba/online/online_chkobba_view.dart',
      'lib/features/chkobba/chkobba_parts/chkobba_manual_bar.dart',
    ];
    final literal = RegExp(
      r"'[^'\n]*(Le Jeu|Objectif|Distribution|Comment Jouer|Points|Valeurs|Partie |Vous avez|À vous|Tour de l|Somme |Choisis|Touche des|En attente)[^'\n]*'",
    );
    for (final path in files) {
      for (final line in File(path).readAsLinesSync()) {
        if (line.trimLeft().startsWith('//')) continue;
        expect(literal.hasMatch(line), isFalse, reason: '$path : $line');
      }
    }
  });
}
