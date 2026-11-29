import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/reaction_stickers.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_mascot.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard card(ChkobbaSuit suit, int rank) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

/// Le joueur pose le 9 de bâtons sur le 9 de coupes seul sur le tapis : Chkobba.
ChkobbaState chkobbaSetup() => ChkobbaState(
      targetScore: 11,
      deck: const [],
      hands: {
        Player.player: [card(ChkobbaSuit.batons, 9)],
        Player.opponent: [card(ChkobbaSuit.deniers, 2)],
      },
      table: [card(ChkobbaSuit.coupes, 9)],
      won: {Player.player: [], Player.opponent: []},
      chkobbas: {Player.player: 0, Player.opponent: 0},
      scores: {Player.player: 0, Player.opponent: 0},
      lastCapturer: null,
      turn: Player.player,
      starter: Player.player,
      round: 1,
      winner: null,
    );

/// Prise simple : le 9 de bâtons ramasse le 9 de coupes, un 2 reste sur le tapis.
ChkobbaState priseSetup() => ChkobbaState(
      targetScore: 11,
      deck: const [],
      hands: {
        Player.player: [card(ChkobbaSuit.batons, 9)],
        Player.opponent: [card(ChkobbaSuit.deniers, 2)],
      },
      table: [card(ChkobbaSuit.coupes, 9), card(ChkobbaSuit.deniers, 2)],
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
  group('ChkobbaController : mascotte GIF (#1120)', () {
    tearDown(() {
      reactionStickers.value = true;
    });

    test('réglage désactivé : aucune mascotte après une Chkobba', () {
      fakeAsync((async) {
        reactionStickers.value = false;
        final ctrl = ChkobbaController(
          targetScore: 11,
          level: ChkobbaAiLevel.facile,
          initialState: chkobbaSetup(),
        );

        ctrl.tapPlayerCard('batons-9');
        expect(ctrl.mascotVisible, isFalse);

        ctrl.dispose();
      });
    });

    test('aucune mascotte au départ', () {
      final ctrl = ChkobbaController(
        targetScore: 11,
        level: ChkobbaAiLevel.facile,
        initialState: chkobbaSetup(),
      );
      expect(ctrl.mascotVisible, isFalse);
      ctrl.dispose();
    });

    test('Chkobba du joueur : mascotte visible, adversaire fâché = transparent',
        () {
      fakeAsync((async) {
        final ctrl = ChkobbaController(
          targetScore: 11,
          level: ChkobbaAiLevel.facile,
          initialState: chkobbaSetup(),
        );

        ctrl.tapPlayerCard('batons-9');
        expect(ctrl.mascotVisible, isTrue);
        expect(ctrl.mascotTransparent, isTrue);

        async.elapse(ChkobbaController.reactionDuration);
        expect(ctrl.mascotVisible, isFalse);

        ctrl.dispose();
      });
    });

    test('prise simple : mascotte visible et opaque (adversaire neutre)', () {
      fakeAsync((async) {
        final ctrl = ChkobbaController(
          targetScore: 11,
          level: ChkobbaAiLevel.facile,
          initialState: priseSetup(),
        );

        ctrl.tapPlayerCard('batons-9');
        expect(ctrl.mascotVisible, isTrue);
        expect(ctrl.mascotTransparent, isFalse);

        ctrl.dispose();
      });
    });

    test('durée d\'affichage de la mascotte : 2 s', () {
      expect(
        ChkobbaController.reactionDuration,
        const Duration(milliseconds: 2000),
      );
    });
  });

  group('MascotMood', () {
    test('mascotte transparente seulement pour fâché ou très content', () {
      expect(mascotIsTransparent(opponentMascotMood(chkobba: Player.player)),
          isTrue);
      expect(mascotIsTransparent(opponentMascotMood(chkobba: Player.opponent)),
          isTrue);
      expect(mascotIsTransparent(opponentMascotMood()), isFalse);
    });
  });
}
