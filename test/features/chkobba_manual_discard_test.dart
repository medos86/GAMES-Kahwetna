import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

ChkobbaCard _card(int rank, [ChkobbaSuit suit = ChkobbaSuit.batons]) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

// Tapis sans prise possible pour un 7 : jeter est une pose (#1179).
ChkobbaController _ctrl() => ChkobbaController(
      targetScore: 11,
      level: ChkobbaAiLevel.difficile,
      mode: ChkobbaMode.manuel,
      initialState: ChkobbaState(
        targetScore: 11,
        deck: const [],
        hands: {
          Player.player: [_card(7), _card(2, ChkobbaSuit.coupes)],
          Player.opponent: [_card(1, ChkobbaSuit.epees)],
        },
        table: [_card(9, ChkobbaSuit.coupes)],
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
  test('deuxième tap sur la carte choisie la jette (#1209)', () {
    final ctrl = _ctrl();
    addTearDown(ctrl.dispose);
    ctrl.tapPlayerCard('batons-7');
    expect(ctrl.manualCardId, 'batons-7');
    ctrl.tapPlayerCard('batons-7');
    final hand = ctrl.game.hands[Player.player]!.map((c) => c.id).toList();
    final table = ctrl.game.table.map((c) => c.id).toList();
    expect(hand, isNot(contains('batons-7')));
    expect(table, contains('batons-7'));
    expect(ctrl.manualCardId, isNull);
  });

  test('un seul tap sur la carte ne la jette pas', () {
    final ctrl = _ctrl();
    addTearDown(ctrl.dispose);
    ctrl.tapPlayerCard('batons-7');
    final hand = ctrl.game.hands[Player.player]!.map((c) => c.id).toList();
    expect(hand, contains('batons-7'));
  });

  test('retoucher la carte désélectionne le tapis', () {
    final ctrl = _ctrl();
    addTearDown(ctrl.dispose);
    ctrl.tapPlayerCard('batons-7');
    ctrl.tapTableCard('coupes-9');
    expect(ctrl.manualTableIds, {'coupes-9'});
    ctrl.tapPlayerCard('batons-7');
    expect(ctrl.manualTableIds, isEmpty);
    expect(ctrl.manualCardId, 'batons-7');
    final hand = ctrl.game.hands[Player.player]!.map((c) => c.id).toList();
    expect(hand, contains('batons-7'));
  });

  test('plus de zone Jeter : seul le second tap jette', () {
    final ctrl = _ctrl();
    addTearDown(ctrl.dispose);
    ctrl.tapPlayerCard('batons-7');
    ctrl.tapPlayerCard('batons-7');
    expect(ctrl.game.table.length, 2);
  });
}
