import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/pressable.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Issue #1547 : le choix de niveau est un segmented control compact (3 segments
// de largeur égale, une seule rangée), et non plus trois grandes cartes.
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

Finder _segment(String label) => find.byWidgetPredicate(
      (w) => w is Pressable && (w.semanticLabel ?? '').startsWith(label),
    );

void main() {
  testWidgets('les trois niveaux tiennent sur une seule rangée compacte',
      (tester) async {
    await _pumpMenuOnGame(tester, 'Chkobba');
    final first = tester.getRect(_segment(Strings.levelEasy).first);
    final second = tester.getRect(_segment(Strings.levelMedium).first);
    final third = tester.getRect(_segment(Strings.levelHard).first);
    // Même rangée : même ordonnée de départ.
    expect(first.top, second.top);
    expect(second.top, third.top);
    // Compact : chaque segment reste bas (pas de carte de 150 px).
    expect(first.height, lessThan(60));
    expect(first.width, closeTo(second.width, 2));
  });

  testWidgets('un tap sur un segment sélectionne ce niveau', (tester) async {
    await _pumpMenuOnGame(tester, 'Chkobba');
    await tester.tap(_segment(Strings.levelHard).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Pressable &&
            w.semanticLabel == '${Strings.levelHard}, sélectionné',
      ),
      findsOneWidget,
    );
    expect(
      difficultyOptions
          .firstWhere((o) => o.difficulty == Difficulty.difficile)
          .label,
      Strings.levelHard,
    );
  });
}
