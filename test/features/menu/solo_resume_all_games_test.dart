// Menu de reprise identique pour tous les jeux solo (#2217) : carte « Partie en cours »,
// « Reprendre » et « Nouvelle partie » dans le menu, jamais de dialogue.
import 'package:flutter/material.dart' hide Switch;
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/comic_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _cases = <(String route, String key)>[
  ('/domino', 'domino'),
  ('/ludo', 'ludo'),
  ('/rami', 'rami'),
  ('/coinche', 'coinche'),
];

Future<List<LaunchRequest>> _pumpMenu(
  WidgetTester tester,
  String route,
  String key,
) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
    'kahwetne-save-$key': '{}',
  });
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final launched = <LaunchRequest>[];
  final entry = gameEntries.firstWhere((g) => g.route == route);
  await tester.pumpWidget(
    MaterialApp(
      home: MainMenuScreen(onPlay: launched.add, initialGame: entry),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(entry.name).first);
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
  for (final (route, key) in _cases) {
    testWidgets('$route : Reprendre et Nouvelle partie, sans dialogue', (
      tester,
    ) async {
      await _pumpMenu(tester, route, key);

      expect(_comic('Reprendre'), findsOneWidget);
      expect(_comic('Nouvelle partie'), findsOneWidget);
      expect(find.text(Strings.resumeTitle), findsNothing);
      await _tearDown(tester);
    });

    testWidgets('$route : Reprendre lance le jeu, sauvegarde gardée', (
      tester,
    ) async {
      final launched = await _pumpMenu(tester, route, key);

      await tester.tap(_comic('Reprendre'));
      await tester.pump(const Duration(milliseconds: 300));
      tester.takeException();

      expect(launched, hasLength(1));
      expect(launched.single.game.route, route);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('kahwetne-save-$key'), '{}');
      await _tearDown(tester);
    });
  }
}
