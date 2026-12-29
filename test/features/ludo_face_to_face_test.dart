import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/ludo/ludo_face_to_face.dart';
import 'package:kahwetne/features/ludo/ludo_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mode face à face du Ludo (#2345).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final toggle = find.byKey(const Key('ludoFaceToFaceToggle'));

  int turned(WidgetTester tester) => tester
      .widgetList<RotatedBox>(find.byType(RotatedBox))
      .where((box) => box.quarterTurns == 2)
      .length;

  Future<void> open(
    WidgetTester tester, {
    required int players,
    Size size = const Size(400, 850),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: LudoScreen(difficulty: Difficulty.facile, players: players),
      ),
    );
    // Pas de pumpAndSettle : le dé pulse en boucle.
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('à 1 joueur : ni bouton ni carte tournée', (tester) async {
    await open(tester, players: 1);
    expect(toggle, findsNothing);
    expect(turned(tester), 0);
  });

  testWidgets('à 2 joueurs : la carte d’en face est tournée', (tester) async {
    await open(tester, players: 2);
    expect(toggle, findsOneWidget);
    expect(turned(tester), 1);
  });

  testWidgets('à 4 joueurs : les deux cartes du haut tournent', (tester) async {
    await open(tester, players: 4);
    expect(turned(tester), 2);
  });

  testWidgets('le bouton désactive et mémorise le choix', (tester) async {
    await open(tester, players: 2);
    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 100));
    expect(turned(tester), 0);
    expect(await loadLudoFaceToFace(), isFalse);
    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 100));
    expect(turned(tester), 1);
    expect(await loadLudoFaceToFace(), isTrue);
  });

  testWidgets('choix désactivé relu à l’ouverture', (tester) async {
    SharedPreferences.setMockInitialValues({ludoFaceToFaceKey: false});
    await open(tester, players: 2);
    expect(turned(tester), 0);
  });

  testWidgets('paysage court : ni bouton ni rotation', (tester) async {
    await open(tester, players: 2, size: const Size(900, 420));
    expect(toggle, findsNothing);
    expect(turned(tester), 0);
  });
}
