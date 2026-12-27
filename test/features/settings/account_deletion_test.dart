import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
            onPressed: () => confirmAndDeleteAccount(context, deleter: deleter),
            child: const Text('Ouvrir'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('annuler ne supprime rien', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(() async => calls++));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();
    expect(find.text('Supprimer mon compte ?'), findsOneWidget);

    await tester.tap(find.byKey(const Key('cancel-delete')));
    await tester.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('Ton compte est supprimé.'), findsNothing);
  });

  testWidgets('confirmer supprime le compte et affiche la fin', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(() async => calls++));
    await tester.tap(find.text('Ouvrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('confirm-delete')));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Ton compte est supprimé.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('account-ok')));
    await tester.pumpAndSettle();
    expect(find.text('Ton compte est supprimé.'), findsNothing);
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
    expect(find.text('Ton compte est supprimé.'), findsNothing);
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
