import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/domino/domino_info.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/features/rami/rami_info.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:kahwetne/game/rami.dart' as rami;
import 'package:kahwetne/widgets/game_header.dart';
import 'package:kahwetne/widgets/game_info_plates.dart';
import 'package:kahwetne/widgets/seat_info_line.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Jauge de cadre et plaques d'info du Domino et du Rami.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('marge et adversaire le plus proche du seuil', () {
    final game = rami.newMatch(100);
    expect(ramiMargin(game, 0), 100);
    expect(ramiClosestOpponent(game, 0), 1);
  });

  Future<void> check(
    WidgetTester tester,
    Widget screen,
    Type gauge,
    double maxHeader,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: screen));
    await tester.pump();
    expect(find.byType(gauge), findsOneWidget);
    expect(find.byType(GameInfoPlates), findsOneWidget);
    // L'en-tête ne grandit pas : le plateau garde sa taille.
    expect(
      tester.getSize(find.byType(GameHeader)).height,
      lessThanOrEqualTo(maxHeader),
    );
    await tester.tap(find.byType(GameInfoPlates));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SeatInfoLine), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 10));
  }

  testWidgets('Domino : jauge, plaques et détail', (tester) async {
    await check(
      tester,
      const DominoScreen(difficulty: Difficulty.facile, targetScore: 50),
      DominoFrameGauge,
      64,
    );
  });

  testWidgets('Rami : jauge, plaques et détail', (tester) async {
    await check(
      tester,
      const RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
      RamiFrameGauge,
      56,
    );
  });
}
