import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/app/fresh_start.dart';
import 'package:kahwetne/core/services/local_data.dart';
import 'package:kahwetne/core/services/profile_store.dart';
import 'package:kahwetne/features/settings/account_deletion.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Écran de test : un bouton qui ouvre la suppression avec un faux [deleter].
Widget _host(AccountDeleter deleter) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => confirmAndDeleteAccount(
              context,
              deleter: deleter,
              clearData: () => clearPlayerData(clearCache: () async {}),
            ),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => onFreshStart = null);

  testWidgets('annuler ne supprime rien', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(() async => calls++));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer mon compte ?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('cancel-delete')));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(await hasSavedProfile(), isFalse);
  });

  testWidgets('confirmer supprime le compte et repart de zéro', (tester) async {
    var calls = 0;
    var restarts = 0;
    onFreshStart = () => restarts++;
    await tester.pumpWidget(_host(() async => calls++));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(restarts, 1);
    expect(find.byKey(const Key('account-ok')), findsNothing);
  });

  testWidgets('une erreur serveur affiche un message et ne ferme rien',
      (tester) async {
    await tester.pumpWidget(_host(() async => throw Exception('réseau')));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();
    expect(
      find.text('Suppression impossible pour le moment. Réessaie.'),
      findsOneWidget,
    );
  });

  testWidgets('la confirmation utilise le style BD (titre Bangers, boutons BD)',
      (tester) async {
    await tester.pumpWidget(_host(() async {}));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    final title = tester.widget<Text>(find.text('Supprimer mon compte ?'));
    expect(title.style?.fontFamily, 'Bangers');
    expect(find.byKey(const Key('confirm-delete')), findsOneWidget);
    expect(find.byKey(const Key('cancel-delete')), findsOneWidget);
  });

  testWidgets('la suppression efface le profil local (#2243)', (tester) async {
    SharedPreferences.setMockInitialValues({
      profileNamePrefsKey: 'Sfaxi_Lion',
      profileAvatarPrefsKey: 'lion',
    });
    await tester.pumpWidget(_host(() async {}));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();
    expect(await hasSavedProfile(), isFalse);
  });
}
