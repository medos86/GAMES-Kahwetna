import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    }),
  );

  testWidgets('pas de bouton Amis sans écran Amis fourni', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainMenuScreen()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('menu-friends')), findsNothing);
  });

  testWidgets('le bouton Amis ouvre l\'écran fourni', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MainMenuScreen(
          friendsScreen: () async => const Scaffold(
            body: Text('ecran-amis-test'),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('menu-friends')), findsOneWidget);
    await tester.tap(find.byKey(const Key('menu-friends')));
    await tester.pumpAndSettle();
    expect(find.text('ecran-amis-test'), findsOneWidget);
  });
}
