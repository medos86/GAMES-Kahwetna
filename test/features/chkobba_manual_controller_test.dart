import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_board_logic.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard _card(int rank, [Suit suit = Suit.batons]) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

ChkobbaController _manualController() => ChkobbaController(
      targetScore: 11,
      level: AiLevel.facile,
      mode: ChkobbaMode.manuel,
      initialState: ChkobbaState(
        targetScore: 11,
        deck: const [],
        hands: {
          Player.player: [_card(7)],
          Player.opponent: [_card(1, Suit.epees)],
        },
        table: [
          _card(3, Suit.deniers),
          _card(4, Suit.coupes),
          _card(9, Suit.coupes),
        ],
        won: {Player.player: const [], Player.opponent: const []},
        chkobbas: {Player.player: 0, Player.opponent: 0},
        scores: {Player.player: 0, Player.opponent: 0},
        lastCapturer: null,
        turn: Player.player,
        starter: Player.player,
        round: 1,
        winner: null,
      ),
    );

void main() {
  group('mode manuel', () {
    test('choisir une carte puis des cartes du tapis met à jour la somme', () {
      final ctrl = _manualController();
      addTearDown(ctrl.dispose);
      ctrl.tapPlayerCard('batons-7');
      expect(ctrl.manualCardId, 'batons-7');
      ctrl.tapTableCard('deniers-3');
      expect(ctrl.manualTableIds, {'deniers-3'});
      expect(ctrl.manualSum, 3);
    });

    test('somme exacte : la prise part automatiquement (#1178)', () async {
      final ctrl = _manualController();
      addTearDown(ctrl.dispose);
      ctrl.tapPlayerCard('batons-7');
      ctrl.tapTableCard('deniers-3');
      ctrl.tapTableCard('coupes-4');
      // La prise part sans délai ni indice visuel avant (pas de check vert).
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(ctrl.manualCardId, isNull);
      expect(ctrl.game.won[Player.player]!.map((c) => c.id),
          containsAll(['batons-7', 'deniers-3', 'coupes-4']));
    });

    test('recliquer une carte table la désélectionne', () {
      final ctrl = _manualController();
      addTearDown(ctrl.dispose);
      ctrl.tapPlayerCard('batons-7');
      ctrl.tapTableCard('deniers-3');
      ctrl.tapTableCard('deniers-3');
      expect(ctrl.manualTableIds, isEmpty);
    });

    test('toucher le tapis sans carte choisie ne fait rien', () {
      final ctrl = _manualController();
      addTearDown(ctrl.dispose);
      ctrl.tapTableCard('deniers-3');
      expect(ctrl.manualTableIds, isEmpty);
    });

    test('valider une prise légale ramasse les cartes sans message', () {
      final ctrl = _manualController();
      addTearDown(ctrl.dispose);
      ctrl.tapPlayerCard('batons-7');
      ctrl.tapTableCard('deniers-3');
      ctrl.tapTableCard('coupes-4');
      ctrl.validateManual();
      expect(ctrl.game.won[Player.player]!.map((c) => c.id),
          containsAll(['batons-7', 'deniers-3', 'coupes-4']));
      expect(ctrl.feedback, 'Tu prends avec le 7 de bâtons : 3 + 4');
      expect(ctrl.manualCardId, isNull);
    });

    test('poser une carte avec une prise possible : prise ratée (#1181)', () {
      fakeAsync((async) {
        final ctrl = _manualController();
        addTearDown(ctrl.dispose);
        ctrl.tapPlayerCard('batons-7');
        ctrl.discardManual();
        // Séquence rouge : la carte reste sur le tapis le temps du clignotement.
        expect(ctrl.feedback, chkobbaMissedText);
        expect(ctrl.missedFlash, isTrue);
        expect(ctrl.missedCardId, 'batons-7');
        expect(ctrl.missedTableIds, containsAll(['deniers-3', 'coupes-4']));
        expect(ctrl.game.hands[Player.player]!.map((c) => c.id), ['batons-7']);
        expect(ctrl.game.turn, Player.player);
        // Fin du clignotement : la carte et la prise partent vers l'adversaire.
        async.elapse(const Duration(milliseconds: 1400));
        expect(ctrl.missedFlash, isFalse);
        expect(ctrl.missedCardId, isNull);
        expect(ctrl.game.hands[Player.player], isEmpty);
        expect(ctrl.game.won[Player.opponent]!.map((c) => c.id),
            containsAll(['batons-7', 'deniers-3', 'coupes-4']));
        expect(ctrl.game.table.map((c) => c.id), ['coupes-9']);
        expect(ctrl.game.turn, Player.opponent);
      });
    });

    test('toucher le tapis vide pose la carte choisie', () {
      final ctrl = _manualController();
      addTearDown(ctrl.dispose);
      ctrl.tapPlayerCard('batons-7');
      ctrl.discardManual();
      expect(ctrl.manualCardId, isNull);
    });

    test('tapis vide : rien si des cartes du tapis sont choisies', () {
      final ctrl = _manualController();
      addTearDown(ctrl.dispose);
      ctrl.tapPlayerCard('batons-7');
      ctrl.tapTableCard('deniers-3');
      ctrl.discardManual();
      expect(ctrl.manualCardId, 'batons-7');
      expect(ctrl.manualTableIds, {'deniers-3'});
    });
  });
}
