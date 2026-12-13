import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/stats/game_stats_screen.dart';
import 'package:kahwetne/widgets/pressable.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Le bouton « Statistiques » est en haut à droite de l'écran de niveau,
// juste à côté de la configuration, et n'est plus en bas de l'écran.
class _RouteCounter extends NavigatorObserver {
  int pushed = 0;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    pushed++;
  }
}

Future<void> _pumpMenuOnGame(
  WidgetTester tester,
  String game, {
  List<NavigatorObserver> observers = const [],
}) async {
  SharedPreferences.setMockInitialValues({
    'kahwetne.profile.name': 'Sfaxi_Lion',
    'kahwetne.profile.avatarId': 'lion',
  });
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      navigatorObservers: observers,
      home: MainMenuScreen(onPlay: (_) {}),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(game).first);
  await tester.pump(const Duration(milliseconds: 500));
  tester.takeException();
}

Finder _statsButton() => find.byWidgetPredicate(
      (w) => w is Pressable && w.semanticLabel == 'Statistiques',
    );

void main() {
  testWidgets("pas de bouton Statistiques sur l'écran principal",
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
    expect(_statsButton(), findsNothing);
  });

  testWidgets("Statistiques en haut à côté de la configuration",
      (tester) async {
    await _pumpMenuOnGame(tester, 'Chkobba');
    expect(_statsButton(), findsOneWidget);
    final stats = tester.getRect(
      find.descendant(
        of: _statsButton(),
        matching: find.byIcon(Icons.bar_chart),
      ),
    );
    final settings = tester.getRect(find.byIcon(Icons.settings));
    // Même rangée que la configuration (centres alignés), placé à sa gauche.
    expect(stats.center.dy, closeTo(settings.center.dy, 2));
    expect(stats.right, lessThan(settings.left));
    // Plus de bouton « Statistiques » texte en bas de l'écran.
    expect(find.widgetWithText(TextButton, 'Statistiques'), findsNothing);
  });

  testWidgets("un tap sur Statistiques ouvre l'écran des statistiques",
      (tester) async {
    final observer = _RouteCounter();
    await _pumpMenuOnGame(tester, 'Chkobba', observers: [observer]);
    final before = observer.pushed;
    // Appel direct du callback du bouton : vérifie le câblage vers l'écran.
    final button = tester.widget<Pressable>(_statsButton());
    button.onTap!();
    await tester.pump(const Duration(milliseconds: 500));
    expect(observer.pushed, before + 1);
    expect(find.byType(GameStatsScreen), findsOneWidget);
  });
}
