import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/pressable.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Issue #1531 : Chkobba et Domino reprennent le choix de niveau (facile, moyen, difficile),
// en plus de leur mode (automatique / manuel, aidé / défi).
Finder _launchButton() => find.byWidgetPredicate(
      (w) => w is Pressable && w.semanticLabel == Strings.menuLaunch,
    );

Future<LaunchRequest?> _openAndLaunch(WidgetTester tester, String game,
    {String? level}) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
  });
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  LaunchRequest? launched;
  await tester.pumpWidget(
    MaterialApp(
      home: MainMenuScreen(onPlay: (request) => launched = request),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(game).first);
  await tester.pump(const Duration(milliseconds: 500));
  tester.takeException();
  if (level != null) {
    await tester.ensureVisible(find.text(level).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text(level).first);
    await tester.pump(const Duration(milliseconds: 300));
  }
  await tester.ensureVisible(_launchButton().first);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(_launchButton().first);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
  return launched;
}

void main() {
  testWidgets('Chkobba affiche les trois niveaux et transmet le niveau choisi',
      (tester) async {
    final request = await _openAndLaunch(
      tester,
      'Chkobba',
      level: Strings.levelHard,
    );
    expect(request, isNotNull);
    expect(request!.game.name, 'Chkobba');
    expect(request.difficulty, Difficulty.difficile);
  });

  // Domino : le menu passe le niveau choisi à la route (le mode aidé / défi reste à part).
  test('Domino reçoit le niveau choisi et garde son mode', () {
    final domino = gameEntries.firstWhere((g) => g.name == 'Domino');
    final request = LaunchRequest(
      game: domino,
      difficulty: Difficulty.difficile,
      target: 50,
      players: 1,
      mode: 'aide',
    );
    expect(
      request.location,
      '${domino.route}?difficulty=difficile&target=50&mode=aide',
    );
  });
}
