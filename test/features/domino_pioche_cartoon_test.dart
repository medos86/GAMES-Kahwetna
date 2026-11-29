// Domino (#1156) : pioche au coin bas-droit, libellé PIOCHE en style BD (Bangers, contour d'encre).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('#1156 : libellé PIOCHE en Bangers avec contour d\'encre', (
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

    final label = tester.widget<Text>(find.text(t('draw')));
    expect(label.style?.fontFamily, 'Bangers');
    // Contour d'encre : 9 ombres (8 directions + ombre dure).
    expect(label.style?.shadows, hasLength(9));
    expect(tester.takeException(), isNull);
  });

  testWidgets('#1156 : pioche au coin bas-droit', (tester) async {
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

    final pile = tester.getRect(find.byType(DominoPile));
    final screen = tester.getRect(find.byType(DominoScreen));
    expect(pile.center.dx, greaterThan(screen.width * 0.7));
    expect(pile.center.dy, greaterThan(screen.height * 0.6));
  });
}
