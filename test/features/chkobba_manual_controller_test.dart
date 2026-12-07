import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard _card(int rank, [ChkobbaSuit suit = ChkobbaSuit.batons]) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

ChkobbaController _manualController() => ChkobbaController(
      targetScore: 11,
      level: ChkobbaAiLevel.facile,
      mode: ChkobbaMode.manuel,
      initialState: ChkobbaState(
        targetScore: 11,
        deck: const [],
        hands: {
          Player.player: [_card(7)],
          Player.opponent: [_card(1, ChkobbaSuit.epees)],
        },
        table: [
          _card(3, ChkobbaSuit.deniers),
          _card(4, ChkobbaSuit.coupes),
          _card(9, ChkobbaSuit.coupes),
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

    test(
      'somme fausse : clignotement rouge puis carte à l\'adversaire, message affiché',
      () async {
        final ctrl = _manualController();
        addTearDown(ctrl.dispose);
        ctrl.tapPlayerCard('batons-7');
        ctrl.tapTableCard('deniers-3');
        ctrl.validateManual();
        expect(ctrl.missedFlash, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 1300));
        expect(
          ctrl.game.won[Player.opponent]!.map((c) => c.id),
          containsAll(['batons-7', 'deniers-3', 'coupes-4']),
        );
        expect(ctrl.feedback, contains('Prise ratée'));
      },
    );

    test('prise ratée : iguane joué jusqu\'au bout, puis fondu', () {
      fakeAsync((async) {
        final ctrl = _manualController();
        ctrl.tapPlayerCard('batons-7');
        ctrl.tapTableCard('deniers-3');
        ctrl.validateManual();
        // 1,2 s de clignotement rouge, puis l'iguane part avec son animation entière.
        async.elapse(const Duration(milliseconds: 1200));
        expect(ctrl.showcase, ChkobbaShowcase.missed);
        async.elapse(missedAnimationDuration - const Duration(milliseconds: 1));
        expect(ctrl.showcase, ChkobbaShowcase.missed);
        async.elapse(showcaseExitDuration + const Duration(milliseconds: 1));
        expect(ctrl.showcase, isNull);
        ctrl.dispose();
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
