import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/profile_store.dart';
import 'package:kahwetne/features/settings/profile_section.dart';
import 'package:kahwetne/widgets/avatar_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #547 : pseudo définitif (#2243) et validé, avatar cliquable.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      profileNamePrefsKey: 'Sfaxi_Lion',
      profileAvatarPrefsKey: 'lion',
    });
  });

  Future<void> pump(WidgetTester tester) {
    return tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ProfileSection()),
      ),
    );
  }

  testWidgets('affiche le pseudo actuel', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.text('Sfaxi_Lion'), findsOneWidget);
  });

  testWidgets('pseudo déjà saisi : lecture seule, avec cadenas', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Enregistrer'), findsNothing);
    expect(find.text('Pseudo définitif'), findsOneWidget);
    expect(find.byIcon(Icons.lock), findsOneWidget);
  });

  testWidgets('sans pseudo : un nom invalide est refusé', (tester) async {
    SharedPreferences.setMockInitialValues({profileAvatarPrefsKey: 'lion'});
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ab');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('trop court'), findsOneWidget);
    expect((await loadProfile()).name, '');
  });

  testWidgets('sans pseudo : la première saisie est sauvée puis verrouillée', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({profileAvatarPrefsKey: 'lion'});
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tigre_Brave');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect((await loadProfile()).name, 'Tigre_Brave');
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('tap sur l\'avatar ouvre la grille, Valider sauvegarde', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(AvatarView).first);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byWidgetPredicate((w) => w is AvatarView && w.avatarId == 'tiger'),
    );
    await tester.tap(find.text('Choisir'));
    await tester.pumpAndSettle();
    expect((await loadProfile()).avatarId, 'tiger');
    expect(find.text('Avatar mis à jour'), findsOneWidget);
  });
}
