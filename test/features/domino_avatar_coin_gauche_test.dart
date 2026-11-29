// Domino (#1155) : avatar du joueur au coin bas-gauche, pioche au coin bas-droit.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/widgets/turn_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('#1155 : avatar joueur à gauche, pioche à droite en bas', (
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

    final playerAvatar = tester.getRect(find.byType(TurnAvatar).last);
    final pile = tester.getRect(find.byType(DominoPile));
    final screen = tester.getRect(find.byType(DominoScreen));
    // Avatar joueur : moitié gauche de l'écran, en bas.
    expect(playerAvatar.center.dx, lessThan(screen.width / 2));
    expect(playerAvatar.center.dy, greaterThan(screen.height * 0.6));
    // Pioche : moitié droite, à la même rangée en bas.
    expect(pile.center.dx, greaterThan(screen.width / 2));
    expect(pile.center.dy, greaterThan(screen.height * 0.6));
    expect(tester.takeException(), isNull);
  });
}
