import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';

// Libellés du Rami, du Ludo et du compte à rebours Chkobba (issue #1849, lot 3).
void main() {
  tearDown(() => appLanguage.value = AppLanguage.fr);

  test('les libellés de la place suivent la langue courante', () {
    appLanguage.value = AppLanguage.fr;
    expect(tf('ramiSeatBadge', {'name': 'Ali', 'cards': '4'}), 'Ali, 4 cartes');
    appLanguage.value = AppLanguage.en;
    expect(tf('ramiSeatBadge', {'name': 'Ali', 'cards': '4'}), 'Ali, 4 cards');
  });

  test('la note de classement du Ludo utilise le bon ordinal', () {
    appLanguage.value = AppLanguage.fr;
    expect(t('ludoFirst'), '1er');
    expect(tf('ludoNth', {'n': '2'}), '2e');
    appLanguage.value = AppLanguage.en;
    expect(t('ludoFirst'), '1st');
    expect(tf('ludoNth', {'n': '2'}), '2th');
  });

  test('le compte à rebours Chkobba indique le joueur et les secondes', () {
    appLanguage.value = AppLanguage.fr;
    expect(
      tf('chkobbaTurnCountdown', {'who': t('chkobbaYourTurn'), 's': '12'}),
      'À toi, 12 secondes',
    );
    appLanguage.value = AppLanguage.en;
    expect(
      tf('chkobbaTurnCountdown', {'who': t('chkobbaOpponent'), 's': '12'}),
      'Opponent, 12 seconds',
    );
  });

  test('aucun libellé français en dur dans les fichiers migrés', () {
    const files = [
      'lib/features/rami/rami_joker_zones.dart',
      'lib/features/rami/rami_meld_owner_tag.dart',
      'lib/features/rami/rami_seat_badge.dart',
      'lib/features/chkobba/online/turn_countdown.dart',
      'lib/features/ludo/ludo_screen.dart',
    ];
    final literal = RegExp(
      r"'[^'\n]*(Joker à|Avatar du|cartes'|secondes'|Précédent|trois 6|Capture :|arrive |Adversaire|À toi)[^'\n]*'",
    );
    for (final path in files) {
      for (final line in File(path).readAsLinesSync()) {
        if (line.trimLeft().startsWith('//')) continue;
        expect(literal.hasMatch(line), isFalse, reason: '$path : $line');
      }
    }
  });
}
