import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/features/friends/add_friend_field.dart';

// Textes des écrans Amis et suppression de compte (issue #1849) : ils passent
// par i18n et doivent changer avec la langue courante.
void main() {
  tearDown(() => appLanguage.value = AppLanguage.fr);

  test("le message d'envoi suit la langue courante", () {
    appLanguage.value = AppLanguage.fr;
    expect(addFriendMessage(SendOutcome.sent), 'Demande envoyée !');
    appLanguage.value = AppLanguage.en;
    expect(addFriendMessage(SendOutcome.sent), 'Request sent!');
    appLanguage.value = AppLanguage.ar;
    expect(addFriendMessage(SendOutcome.sent), 'تم إرسال الطلب!');
  });

  test('le libellé de demande reçoit son numéro dans chaque langue', () {
    appLanguage.value = AppLanguage.fr;
    expect(tf('requestLabel', {'n': '2'}), 'Demande 2');
    appLanguage.value = AppLanguage.en;
    expect(tf('requestLabel', {'n': '2'}), 'Request 2');
    appLanguage.value = AppLanguage.ar;
    expect(tf('requestLabel', {'n': '2'}), 'طلب 2');
  });

  test('aucun littéral français en dur dans les écrans migrés', () {
    const files = [
      'lib/features/friends/add_friend_field.dart',
      'lib/features/friends/requests_tab.dart',
      'lib/features/friends/friends_tab.dart',
      'lib/features/friends/friend_code_card.dart',
      'lib/features/friends/invites_tab.dart',
      'lib/features/friends/invite_banner.dart',
      'lib/features/settings/account_deletion.dart',
    ];
    // Un texte visible est une chaîne contenant une lettre accentuée ou un mot
    // français courant, hors commentaires.
    final literal = RegExp(
      r"'[^'\n]*(Aucune|Refuser|Accepter|Supprimer|Annuler|Demande|Code )[^'\n]*'",
    );
    for (final path in files) {
      final lines = File(path).readAsLinesSync();
      for (final line in lines) {
        if (line.trimLeft().startsWith('//')) continue;
        expect(literal.hasMatch(line), isFalse, reason: '$path : $line');
      }
    }
  });
}
