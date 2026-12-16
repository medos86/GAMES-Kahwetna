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

  // #1847 : pastille sur le bouton Amis du menu principal.
  testWidgets('pastille avec le nombre de demandes reçues', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MainMenuScreen(
          incomingRequests: Stream.value(const ['alice', 'bob']),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('menu-friends-badge')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('pas de pastille sans demande', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MainMenuScreen(
          incomingRequests: Stream.value(const []),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('menu-friends-badge')), findsNothing);
    expect(find.byKey(const Key('menu-friends')), findsOneWidget);
  });
}
