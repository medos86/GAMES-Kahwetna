import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/features/chkobba/online/online_chkobba_controller.dart';

// Messages de refus et de temps écoulé (Chkobba en ligne) et libellés Coinche
// (issue #1849, lot 5) : ils passent par i18n et suivent la langue courante.
void main() {
  tearDown(() => appLanguage.value = AppLanguage.fr);

  test('le refus de coup suit la langue courante', () {
    appLanguage.value = AppLanguage.fr;
    expect(rejectionText(MoveRejection.notYourTurn), "Ce n'est pas ton tour");
    appLanguage.value = AppLanguage.en;
    expect(rejectionText(MoveRejection.notYourTurn), "It's not your turn");
    expect(
      rejectionText(MoveRejection.illegalCapture),
      'Wrong sum: capture refused',
    );
  });

  test('les libellés de la Coinche existent dans les trois langues', () {
    for (final lang in AppLanguage.values) {
      appLanguage.value = lang;
      expect(t('coincheNoBid'), isNotEmpty);
      expect(t('coincheMade'), isNotEmpty);
      expect(t('coincheFailed'), isNotEmpty);
    }
  });

  test('le contrat courant reçoit valeur, couleur et annonceur', () {
    appLanguage.value = AppLanguage.en;
    expect(
      tf('coincheCurrent', {'v': '100', 'suit': '♦', 'bidder': 'You'}),
      'Current: 100 ♦ · You',
    );
  });

  test('aucun message français en dur dans les fichiers migrés', () {
    const files = [
      'lib/features/chkobba/online/online_chkobba_controller.dart',
      'lib/features/coinche/coinche_contract_label.dart',
      'lib/features/coinche/coinche_layout.dart',
      'lib/features/coinche/coinche_parts/coinche_footer_summary.dart',
    ];
    final literal = RegExp(
      r"'[^'\n]*(Ce n|Cette carte|Somme incorrecte|Temps écoulé|Aucune annonce|Actuel :|Enchères|Victoire|Défaite|Capot|Contrat réussi|Chute)[^'\n]*'",
    );
    for (final path in files) {
      for (final line in File(path).readAsLinesSync()) {
        if (line.trimLeft().startsWith('//')) continue;
        expect(literal.hasMatch(line), isFalse, reason: '$path : $line');
      }
    }
  });
}
