import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/chkobba/chkobba_card_face.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';
import 'package:kahwetne/features/menu/menu_models.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/widgets/chkobba_mascot.dart';
import 'package:kahwetne/widgets/reaction_sticker.dart';
import 'package:kahwetne/widgets/turn_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

ChkobbaCard _card(ChkobbaSuit suit, int rank) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

/// Issue #965 : la mascotte s'affiche sur le tapis, jamais à côté de l'avatar (#1120).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cardAnimations.value = false;
  });

  testWidgets(
    'prise simple : la mascotte est sur le tapis, pas sur l\'avatar',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844) * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: ChkobbaScreen(
            difficulty: Difficulty.facile,
            targetScore: 11,
            initialState: ChkobbaState(
              targetScore: 11,
              deck: const [],
              hands: {
                Player.player: [_card(ChkobbaSuit.batons, 9)],
                Player.opponent: [_card(ChkobbaSuit.deniers, 2)],
              },
              table: [
                _card(ChkobbaSuit.coupes, 9),
                _card(ChkobbaSuit.deniers, 4),
              ],
              won: {Player.player: [], Player.opponent: []},
              chkobbas: {Player.player: 0, Player.opponent: 0},
              scores: {Player.player: 0, Player.opponent: 0},
              lastCapturer: null,
              turn: Player.player,
              starter: Player.player,
              round: 1,
              winner: null,
            ),
          ),
        ),
      );
      await tester.pump();

      final play = tester.widget<ChkobbaCardFace>(
        find.byWidgetPredicate(
          (w) => w is ChkobbaCardFace && w.card.id == 'batons-9',
        ),
      );
      play.onTap!();
      await tester.pump();

      expect(find.byType(ChkobbaMascot), findsOneWidget);
      expect(find.byType(ReactionSticker), findsNothing);
      expect(
        find.descendant(
          of: find.byType(TurnAvatar),
          matching: find.byType(ChkobbaMascot),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
