// Écran « Niveau et score » en style BD (#1869) : fond en dégradé sans image,
// Solo / En ligne en ComicButton, modes sans sous-titres.
import 'package:flutter/material.dart' hide Switch;
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/theme/game_style.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/comic_button.dart';
import 'package:material_ui/material_ui.dart' show Switch;
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _pumpMenuOnGame(WidgetTester tester, String game) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
  });
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(home: MainMenuScreen(onPlay: (_) {})),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(game).first);
  await tester.pump(const Duration(milliseconds: 500));
  tester.takeException();
}

void main() {
  testWidgets('écran niveau : aucune image de jeu, fond en dégradé',
      (tester) async {
    await _pumpMenuOnGame(tester, 'Chkobba');
    final images = tester.widgetList<Image>(find.byType(Image));
    for (final image in images) {
      final provider = image.image;
      if (provider is AssetImage) {
        expect(provider.assetName, isNot(contains('/rays_')));
      }
    }
    expect(GameStyle.current.levelGradient, hasLength(2));
  });

  testWidgets('écran niveau Chkobba : dégradé aux couleurs du bouton',
      (tester) async {
    await _pumpMenuOnGame(tester, 'Chkobba');
    final chkobba = gameEntries.firstWhere((g) => g.name == 'Chkobba');
    final colors = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.gradient)
        .whereType<LinearGradient>()
        .map((g) => g.colors)
        .toList();
    expect(
      colors.any(
        (c) =>
            c.length == 2 &&
            c[0] == chkobba.gradientFrom &&
            c[1] == chkobba.gradientTo,
      ),
      isTrue,
    );
  });

  testWidgets('Solo et En ligne sont des boutons BD', (tester) async {
    await _pumpMenuOnGame(tester, 'Chkobba');
    expect(find.widgetWithText(ComicButton, 'Solo'), findsOneWidget);
    expect(find.widgetWithText(ComicButton, 'En ligne'), findsOneWidget);
  });

  testWidgets('modes Chkobba : libellés seuls, sans sous-titre',
      (tester) async {
    await _pumpMenuOnGame(tester, 'Chkobba');
    expect(find.text(Strings.setupAutoCapture), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);
    expect(find.text('Un clic, la meilleure prise'), findsNothing);
    expect(find.text('Tu choisis tes cartes'), findsNothing);
  });

  testWidgets('niveau de difficulté reste sélectionnable', (tester) async {
    await _pumpMenuOnGame(tester, 'Chkobba');
    await tester.tap(find.text(Strings.levelHard).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
  });
}
