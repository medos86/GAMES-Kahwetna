// Reprendre une partie Chkobba : seulement en Solo, jamais en En ligne (#2053).
import 'package:flutter/material.dart' hide Switch;
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/services/saved_game_store.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/comic_button.dart';
import 'package:kahwetne/widgets/setup/resume_card.dart';
import 'package:material_ui/material_ui.dart' show Switch;
import 'package:shared_preferences/shared_preferences.dart';

const _saveKey = 'kahwetne-save-chkobba';

Future<List<LaunchRequest>> _pumpMenuWithSave(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
    _saveKey: '{}',
  });
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final launched = <LaunchRequest>[];
  await tester.pumpWidget(
    MaterialApp(home: MainMenuScreen(onPlay: launched.add)),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text('Chkobba').first);
  await tester.pump(const Duration(milliseconds: 500));
  tester.takeException();
  return launched;
}

Finder _comic(String label) =>
    find.widgetWithText(ComicButton, label, skipOffstage: false);

Future<void> _tearDown(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  testWidgets('Solo avec sauvegarde : Reprendre et Nouvelle partie visibles', (
    tester,
  ) async {
    await _pumpMenuWithSave(tester);

    expect(_comic('Reprendre'), findsOneWidget);
    expect(_comic('Nouvelle partie'), findsOneWidget);
    expect(find.text('Partie en cours'), findsNothing);
    await _tearDown(tester);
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
    await _tearDown(tester);
  });

  testWidgets('Reprendre lance la Chkobba solo sans effacer la sauvegarde', (
    tester,
  ) async {
    final launched = await _pumpMenuWithSave(tester);

    await tester.tap(_comic('Reprendre'));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(launched, hasLength(1));
    expect(launched.single.game.name, 'Chkobba');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_saveKey), '{}');
    await _tearDown(tester);
  });

  testWidgets('Nouvelle partie masque la carte de reprise', (tester) async {
    await _pumpMenuWithSave(tester);

    expect(find.byType(ResumeCard), findsOneWidget);
    await tester.tap(_comic('Nouvelle partie'));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(find.byType(ResumeCard), findsNothing);
    expect(_comic('Reprendre'), findsNothing);
    expect(_comic('Nouvelle partie'), findsOneWidget);
    await _tearDown(tester);
  });

  testWidgets('Nouvelle partie : réglages, puis efface la sauvegarde et lance',
      (
    tester,
  ) async {
    final launched = await _pumpMenuWithSave(tester);

    expect(find.byType(Switch), findsNothing);
    await tester.tap(_comic('Nouvelle partie'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(launched, isEmpty);
    final launch = find.textContaining('Lancer la partie');
    await tester.ensureVisible(launch);
    await tester.pump();
    await tester.tap(launch);
    await tester.pump(const Duration(milliseconds: 500));
    tester.takeException();

    expect(launched, hasLength(1));
    expect(launched.single.game.name, 'Chkobba');
    expect(
      await const SharedPreferencesSavedGameStore().load('chkobba'),
      isNull,
    );
    await _tearDown(tester);
  });
}
