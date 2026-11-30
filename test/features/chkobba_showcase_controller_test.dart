import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/reaction_stickers.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard card(ChkobbaSuit suit, int rank) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

ChkobbaState setup({
  required List<ChkobbaCard> hand,
  required List<ChkobbaCard> table,
}) =>
    ChkobbaState(
      targetScore: 11,
      deck: const [],
      hands: {
        Player.player: hand,
        Player.opponent: [card(ChkobbaSuit.deniers, 2)],
      },
      table: table,
      won: {Player.player: [], Player.opponent: []},
      chkobbas: {Player.player: 0, Player.opponent: 0},
      scores: {Player.player: 0, Player.opponent: 0},
      lastCapturer: null,
      turn: Player.player,
      starter: Player.player,
      round: 1,
      winner: null,
    );

void main() {
  group('ChkobbaController : célébration plein tapis (#1189)', () {
    tearDown(() {
      reactionStickers.value = true;
    });

    test('Chkobba du joueur : célébration Chkobba puis fin après la durée', () {
      fakeAsync((async) {
        final ctrl = ChkobbaController(
          targetScore: 11,
          level: ChkobbaAiLevel.facile,
          initialState: setup(
            hand: [card(ChkobbaSuit.batons, 9)],
            table: [card(ChkobbaSuit.coupes, 9)],
          ),
        );

        ctrl.tapPlayerCard('batons-9');
        expect(ctrl.showcase, ChkobbaShowcase.chkobba);

        async.elapse(ChkobbaController.showcaseDuration);
        expect(ctrl.showcase, isNull);

        ctrl.dispose();
      });
    });

    test('7 de carreau capturé : célébration 7', () {
      fakeAsync((async) {
        final ctrl = ChkobbaController(
          targetScore: 11,
          level: ChkobbaAiLevel.facile,
          initialState: setup(
            hand: [card(ChkobbaSuit.deniers, 7)],
            table: [
              card(ChkobbaSuit.coupes, 7),
              card(ChkobbaSuit.deniers, 2),
            ],
          ),
        );

        ctrl.tapPlayerCard('deniers-7');
        expect(ctrl.showcase, ChkobbaShowcase.seven);

        ctrl.dispose();
      });
    });

    test('prise ordinaire : aucune célébration', () {
      fakeAsync((async) {
        final ctrl = ChkobbaController(
          targetScore: 11,
          level: ChkobbaAiLevel.facile,
          initialState: setup(
            hand: [card(ChkobbaSuit.batons, 9)],
            table: [card(ChkobbaSuit.coupes, 9), card(ChkobbaSuit.deniers, 4)],
          ),
        );

        ctrl.tapPlayerCard('batons-9');
        expect(ctrl.showcase, isNull);

        ctrl.dispose();
      });
    });

    test('réglage désactivé : aucune célébration', () {
      fakeAsync((async) {
        reactionStickers.value = false;
        final ctrl = ChkobbaController(
          targetScore: 11,
          level: ChkobbaAiLevel.facile,
          initialState: setup(
            hand: [card(ChkobbaSuit.batons, 9)],
            table: [card(ChkobbaSuit.coupes, 9)],
          ),
        );

        ctrl.tapPlayerCard('batons-9');
        expect(ctrl.showcase, isNull);

        ctrl.dispose();
      });
    });
  });
}
