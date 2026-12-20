// Reprendre une partie Chkobba : seulement en Solo, jamais en En ligne (#2053).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/saved_game_store.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/comic_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpMenuWithSave(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
    SharedPreferencesSavedGameStore.keyFor('chkobba'): '{}',
  });
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(home: MainMenuScreen(onPlay: (_) {})));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text('Chkobba').first);
  await tester.pump(const Duration(milliseconds: 500));
  tester.takeException();
}

Finder _comic(String label) =>
    find.widgetWithText(ComicButton, label, skipOffstage: false);

void main() {
  testWidgets('Solo avec sauvegarde : Reprendre visible, pas de dialogue', (
    tester,
  ) async {
    await _pumpMenuWithSave(tester);

    // Solo est sélectionné par défaut : le bouton Reprendre est proposé.
    expect(_comic('Reprendre'), findsOneWidget);
    expect(_comic('Nouvelle partie'), findsOneWidget);
    expect(find.text('Partie en cours'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('En ligne : aucun bouton Reprendre ni Nouvelle partie', (
    tester,
  ) async {
    await _pumpMenuWithSave(tester);

    await tester.tap(find.byKey(const ValueKey('table-card-online')));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(_comic('Reprendre'), findsNothing);
    expect(_comic('Nouvelle partie'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });
}
