// Domino (#2334) : bulle « Passe ! » du côté du joueur bloqué.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/features/domino/domino_state_effects.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';
import 'package:material_ui/material_ui.dart';

Widget _effect(DominoState game, Player seat) => MaterialApp(
      home: Scaffold(
        body: DominoPassEffect(
          game: game,
          seat: seat,
          child: const SizedBox(width: 200, height: 60),
        ),
      ),
    );

void main() {
  final start = newDominoRound(targetScore: 100, random: () => 0.5)
      .copyWith(turn: Player.player);
  final passed = start.copyWith(turn: Player.opponent, consecutivePasses: 1);

  testWidgets('#2334 : bulle chez celui qui passe, puis disparaît', (
    tester,
  ) async {
    await tester.pumpWidget(_effect(start, Player.player));
    expect(find.text(t('passBubble')), findsNothing);
    await tester.pumpWidget(_effect(passed, Player.player));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(t('passBubble')), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text(t('passBubble')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('#2334 : rien chez l\'autre joueur', (tester) async {
    await tester.pumpWidget(_effect(start, Player.opponent));
    await tester.pumpWidget(_effect(passed, Player.opponent));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text(t('passBubble')), findsNothing);
  });
}
