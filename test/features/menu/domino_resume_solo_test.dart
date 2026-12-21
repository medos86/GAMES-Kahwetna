// Reprendre une partie Domino : même comportement que Chkobba (boutons dans le menu,
// jamais de dialogue, et la reprise garde difficulté et score sauvegardés).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/comic_button.dart';
import 'package:kahwetne/widgets/pressable.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _saveKey = 'kahwetne-save-domino';

// La carte d'un jeu est un Pressable étiqueté par son nom (le nom écrit n'est
// affiché que pour la carte centrée).
Finder _gameCard(String name) =>
    find.byWidgetPredicate((w) => w is Pressable && w.semanticLabel == name);

Future<List<LaunchRequest>> _pumpMenuWithDominoSave(
  WidgetTester tester, {
  Map<String, Object> extra = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
    _saveKey: '{}',
    ...extra,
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
  // Une carte non centrée fait défiler le carrousel ; un second appui sélectionne le jeu.
  await tester.tap(_gameCard('Domino').hitTestable().first);
  await tester.pump(const Duration(milliseconds: 1500));
  await tester.tap(_gameCard('Domino').hitTestable().first);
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
  testWidgets('Domino solo : Reprendre et Nouvelle partie, sans dialogue', (
    tester,
  ) async {
    await _pumpMenuWithDominoSave(tester);

    expect(_comic('Reprendre'), findsOneWidget);
    expect(_comic('Nouvelle partie'), findsOneWidget);
    expect(find.text('Partie en cours'), findsNothing);
    await _tearDown(tester);
  });

  testWidgets('Reprendre lance le Domino sans effacer la sauvegarde', (
    tester,
  ) async {
    final launched = await _pumpMenuWithDominoSave(tester);

    await tester.tap(_comic('Reprendre'));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(launched, hasLength(1));
    expect(launched.single.game.name, 'Domino');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_saveKey), '{}');
    await _tearDown(tester);
  });

  testWidgets('Reprendre garde la difficulté et le score sauvegardés', (
    tester,
  ) async {
    final launched = await _pumpMenuWithDominoSave(
      tester,
      extra: {
        'kahwetne-difficulty-domino': Difficulty.moyen.name,
        'kahwetne-target-domino': 100,
      },
    );

    await tester.tap(_comic('Reprendre'));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(launched.single.difficulty, Difficulty.moyen);
    expect(launched.single.target, 100);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getString('kahwetne-difficulty-domino'),
      Difficulty.moyen.name,
    );
    expect(prefs.getInt('kahwetne-target-domino'), 100);
    await _tearDown(tester);
  });

  testWidgets('Nouvelle partie efface la sauvegarde Domino puis lance', (
    tester,
  ) async {
    final launched = await _pumpMenuWithDominoSave(tester);

    await tester.tap(_comic('Nouvelle partie'));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();

    expect(launched, hasLength(1));
    expect(launched.single.game.name, 'Domino');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_saveKey), isNull);
    await _tearDown(tester);
  });
}
