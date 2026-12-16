import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';

// Titres et pluriels du récapitulatif de manche Chkobba (issue #1849, dernier lot).
void main() {
  tearDown(() => appLanguage.value = AppLanguage.fr);

  test('le nombre de manches s\'accorde dans chaque langue', () {
    appLanguage.value = AppLanguage.fr;
    expect(tf('chkRoundOne', {'n': '1'}), '1 manche');
    expect(tf('chkRoundMany', {'n': '3'}), '3 manches');
    appLanguage.value = AppLanguage.en;
    expect(tf('chkRoundOne', {'n': '1'}), '1 round');
    expect(tf('chkRoundMany', {'n': '3'}), '3 rounds');
  });

  test('le titre et le bandeau d\'objectif reçoivent leurs valeurs', () {
    appLanguage.value = AppLanguage.fr;
    expect(tf('chkRoundTitle', {'n': '2'}), 'Manche 2');
    expect(tf('chkTargetBadge', {'n': '11'}), 'OBJECTIF 11 POINTS');
    appLanguage.value = AppLanguage.en;
    expect(tf('chkRoundTitle', {'n': '2'}), 'Round 2');
    expect(tf('chkTargetBadge', {'n': '11'}), 'TARGET 11 POINTS');
  });

  test('aucun libellé français en dur dans le récapitulatif de manche', () {
    const path = 'lib/features/chkobba/chkobba_parts/chkobba_round_cards.dart';
    final literal = RegExp(
      r"'[^'\n]*(Victoire|Défaite|Manche |manche|OBJECTIF|Voir le|Que veux|suivante)[^'\n]*'",
    );
    for (final line in File(path).readAsLinesSync()) {
      if (line.trimLeft().startsWith('//')) continue;
      expect(literal.hasMatch(line), isFalse, reason: line);
    }
  });
}
