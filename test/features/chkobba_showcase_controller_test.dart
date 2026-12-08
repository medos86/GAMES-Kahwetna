import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/reaction_stickers.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard card(Suit suit, int rank) =>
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
        Player.opponent: [card(Suit.deniers, 2)],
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
          level: AiLevel.facile,
          initialState: setup(
            hand: [card(Suit.batons, 9)],
            table: [card(Suit.coupes, 9)],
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
          level: AiLevel.facile,
          initialState: setup(
            hand: [card(Suit.deniers, 7)],
            table: [
              card(Suit.coupes, 7),
              card(Suit.deniers, 2),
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
          level: AiLevel.facile,
          initialState: setup(
            hand: [card(Suit.batons, 9)],
            table: [card(Suit.coupes, 9), card(Suit.deniers, 4)],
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
          level: AiLevel.facile,
          initialState: setup(
            hand: [card(Suit.batons, 9)],
            table: [card(Suit.coupes, 9)],
          ),
        );

        ctrl.tapPlayerCard('batons-9');
        expect(ctrl.showcase, isNull);

        ctrl.dispose();
      });
    });
  });
}
