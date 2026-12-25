// Écran de préparation commun à tous les jeux : en-tête (mascotte et titre) (#2208).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/setup/game_hero.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _openGame(WidgetTester tester, String name) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
  });
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: MainMenuScreen(
        onPlay: (_) {},
        initialGame: gameEntries.firstWhere((game) => game.name == name),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(name).first);
  await tester.pump(const Duration(milliseconds: 500));
  tester.takeException();
}

Future<void> _tearDown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  for (final name in ['Chkobba', 'Domino', 'Belote', 'Ludo', 'Rami']) {
    testWidgets('$name : en-tête de préparation affiché', (tester) async {
      await _openGame(tester, name);
      final hero = find.byType(GameHero);
      expect(hero, findsOneWidget);
      expect(tester.widget<GameHero>(hero).title, name);
      await _tearDown(tester);
    });
  }
}
