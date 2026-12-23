// Feuille Profil du menu principal (#2184).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/profile_sheet.dart';
import 'package:kahwetne/features/settings/profile_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    });
  });

  testWidgets('le profil s\'ouvre en feuille sans quitter l\'accueil', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showProfileSheet(context),
              child: const Text('accueil'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('accueil'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile-sheet')), findsOneWidget);
    expect(find.byType(ProfileSection), findsOneWidget);
    expect(find.text('Sfaxi_Lion'), findsOneWidget);
    // Pas de nouvel écran : l'accueil reste dans la pile.
    expect(find.byType(Scaffold), findsNWidgets(1));
  });
}
