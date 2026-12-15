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

  // #1815 : le menu principal affiche le bouton Amis à côté de Paramètres.
  testWidgets('bouton Amis sur le menu principal (#1815)', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MainMenuScreen()));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const Key('menu-friends')), findsOneWidget);
  });
}
