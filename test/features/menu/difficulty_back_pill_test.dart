import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/widgets/comic/comic_nav_pill.dart';
import 'package:kahwetne/widgets/pressable.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Le Retour de l'écran des niveaux est la même pastille BD jaune que les autres retours.
Finder _backButton() => find.byWidgetPredicate(
      (w) => w is Pressable && w.semanticLabel == Strings.menuBackToGames,
    );

void main() {
  testWidgets('retour des niveaux : pastille BD jaune (ComicNavPill)',
      (tester) async {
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
    expect(_backButton(), findsNothing);

    await tester.tap(find.text('Chkobba').first);
    await tester.pump(const Duration(milliseconds: 500));
    tester.takeException();

    expect(_backButton(), findsOneWidget);
    expect(
      find.descendant(of: _backButton(), matching: find.byType(ComicNavPill)),
      findsOneWidget,
    );
  });
}
