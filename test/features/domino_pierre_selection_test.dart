// Domino (#1157) : la pierre sélectionnée monte sans être rognée par la main.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/features/domino/domino_tiles.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('#1157 : marge haute de la main >= montée (8) + halo (3)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: DominoScreen(difficulty: Difficulty.facile, targetScore: 50),
      ),
    );
    await tester.pump();

    final hand = tester.widget<ListView>(
      find.byWidgetPredicate(
        (w) => w is ListView && w.scrollDirection == Axis.horizontal,
      ),
    );
    final top = hand.padding!.resolve(TextDirection.ltr).top;
    expect(top, greaterThanOrEqualTo(8 + 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('#1157 : pierre sélectionnée entièrement visible dans la main', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: DominoScreen(difficulty: Difficulty.facile, targetScore: 50),
      ),
    );
    await tester.pump();

    final handFinder = find.byWidgetPredicate(
      (w) => w is ListView && w.scrollDirection == Axis.horizontal,
    );
    final viewport = tester.getRect(handFinder);
    // Premier domino de la main, au repos : monté de 8 px il reste dans la zone visible.
    final tile = tester.getRect(
      find.descendant(of: handFinder, matching: find.byType(DominoFace)).first,
    );
    expect(tile.top - 8, greaterThanOrEqualTo(viewport.top));
    expect(tile.bottom, lessThanOrEqualTo(viewport.bottom));
    expect(tester.takeException(), isNull);
  });
}
