// Reprendre une partie : après Solo, jamais au clic sur la carte, jamais en En ligne (#2053).
// Choix Reprendre (un seul bouton Continuer) ou Nouvelle partie (réglages complets).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/comic_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _saveKey = 'kahwetne-save-chkobba';

Future<List<LaunchRequest>> _pumpMenu(
  WidgetTester tester, {
  bool withSave = true,
}) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
    if (withSave) _saveKey: '{}',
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
  // Un tap sur la carte ne doit ouvrir aucun dialogue : on arrive sur l'écran de niveau.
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
    await _pumpMenu(tester);

    expect(_comic('Reprendre'), findsOneWidget);
    expect(_comic(Strings.resumeNew), findsOneWidget);
    expect(find.text('Partie en cours'), findsNothing);
    await _tearDown(tester);
  });

  testWidgets('Solo sans sauvegarde : aucun choix Reprendre', (tester) async {
    await _pumpMenu(tester, withSave: false);

    expect(_comic('Reprendre'), findsNothing);
    expect(_comic(Strings.resumeNew), findsNothing);
    await _tearDown(tester);
  });

  testWidgets('En ligne : aucun bouton Reprendre ni Nouvelle partie', (
    tester,
  ) async {
    await _pumpMenu(tester);

    await tester.tap(find.byKey(const ValueKey('table-card-online')));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(_comic('Reprendre'), findsNothing);
    expect(_comic(Strings.resumeNew), findsNothing);
    await _tearDown(tester);
  });

  testWidgets('Reprendre affiche seulement Continuer, sans réglages', (
    tester,
  ) async {
    await _pumpMenu(tester);

    await tester.tap(_comic('Reprendre'));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(_comic(Strings.resumeContinue), findsOneWidget);
    expect(_comic('Reprendre'), findsNothing);
    expect(
      find.text(Strings.menuDifficultyTitle.toUpperCase()),
      findsNothing,
    );
    await _tearDown(tester);
  });

  testWidgets('Continuer lance la Chkobba solo sans effacer la sauvegarde', (
    tester,
  ) async {
    final launched = await _pumpMenu(tester);

    await tester.tap(_comic('Reprendre'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(_comic(Strings.resumeContinue));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(launched, hasLength(1));
    expect(launched.single.game.name, 'Chkobba');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_saveKey), '{}');
    await _tearDown(tester);
  });

  testWidgets('Nouvelle partie : réglages complets, sans rien effacer', (
    tester,
  ) async {
    final launched = await _pumpMenu(tester);

    await tester.tap(_comic(Strings.resumeNew));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(launched, isEmpty);
    expect(_comic('Reprendre'), findsNothing);
    // Le titre de section est affiché en majuscules (_sectionLabel).
    expect(
      find.text(Strings.menuDifficultyTitle.toUpperCase()),
      findsOneWidget,
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_saveKey), '{}');
    await _tearDown(tester);
  });
}
