// Domino (#2335) : contour rouge quand il reste 1 ou 2 pierres.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/domino/domino_state_effects.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';
import 'package:material_ui/material_ui.dart';

Widget _glow(bool active) => MaterialApp(
      home: Center(
        child: DominoEndNearGlow(
          active: active,
          child: const SizedBox(width: 200, height: 60),
        ),
      ),
    );

BoxDecoration _decoration(WidgetTester tester) => tester
    .widget<DecoratedBox>(
      find.descendant(
        of: find.byType(DominoEndNearGlow),
        matching: find.byType(DecoratedBox),
      ),
    )
    .decoration as BoxDecoration;

void main() {
  tearDown(() => cardAnimations.value = true);

  test('#2335 : proche de finir avec 1 ou 2 pierres', () {
    final game = newDominoRound(targetScore: 100, random: () => 0.5);
    DominoState withHand(int n) => game.copyWith(
          hands: {
            ...game.hands,
            Player.player: game.hands[Player.player]!.take(n).toList(),
          },
        );
    expect(dominoNearEnd(withHand(0), Player.player), isFalse);
    expect(dominoNearEnd(withHand(1), Player.player), isTrue);
    expect(dominoNearEnd(withHand(2), Player.player), isTrue);
    expect(dominoNearEnd(withHand(3), Player.player), isFalse);
  });

  testWidgets('#2335 : contour seulement quand actif', (tester) async {
    await tester.pumpWidget(_glow(false));
    expect(_decoration(tester).border, isNull);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pumpWidget(_glow(true));
    expect(_decoration(tester).border, isNotNull);
    expect(tester.hasRunningAnimations, isTrue);
  });

  testWidgets('#2335 : animations coupées, contour fixe', (tester) async {
    cardAnimations.value = false;
    await tester.pumpWidget(_glow(true));
    expect(_decoration(tester).border, isNotNull);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
