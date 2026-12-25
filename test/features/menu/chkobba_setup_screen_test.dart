// Écran de préparation Chkobba : héros, carte de reprise, mode mémorisé (#2206).
import 'package:flutter/material.dart' hide Switch;
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/comic_button.dart';
import 'package:kahwetne/widgets/setup/game_hero.dart';
import 'package:kahwetne/widgets/setup/resume_card.dart';
import 'package:material_ui/material_ui.dart' show Switch;
import 'package:shared_preferences/shared_preferences.dart';

Future<List<LaunchRequest>> _open(
  WidgetTester tester, [
  Map<String, Object> prefs = const {},
]) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
    ...prefs,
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
  // Police de test plus large : débordement sans effet réel.
  tester.takeException();
  return launched;
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  testWidgets('sans sauvegarde : héros, pas de carte de reprise', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byType(GameHero), findsOneWidget);
    expect(find.byType(ResumeCard), findsNothing);
    await _close(tester);
  });

  testWidgets('avec sauvegarde : score affiché et reprise en mode mémorisé', (
    tester,
  ) async {
    final launched = await _open(tester, {
      'kahwetne-save-chkobba':
          '{"targetScore":21,"scores":{"player":9,"opponent":3}}',
      'kahwetne-mode-chkobba': 'manuel',
      'kahwetne-target-chkobba': 21,
    });
    expect(find.byType(ResumeCard), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    // Changer le réglage de la nouvelle partie ne change pas la reprise.
    await tester.tap(find.widgetWithText(ComicButton, 'Nouvelle partie'));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();
    // Sauvegarde en manuel : l'interrupteur repasse la nouvelle partie en auto.
    await tester.ensureVisible(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump();
    // « Nouvelle partie » ouvert masque la reprise (#2215) : on referme le bloc pour reprendre.
    await tester.tap(find.widgetWithText(ComicButton, 'Nouvelle partie'));
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();
    final resume = find.widgetWithText(ComicButton, 'Reprendre');
    await tester.ensureVisible(resume);
    await tester.pump();
    await tester.tap(resume);
    await tester.pump(const Duration(milliseconds: 300));
    tester.takeException();
    expect(launched.single.mode, 'manuel');
    expect(launched.single.target, 21);
    await _close(tester);
  });
}
