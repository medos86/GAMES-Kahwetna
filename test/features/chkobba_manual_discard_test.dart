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
  test('double-tap sur la carte choisie la jette', () {
    final ctrl = _ctrl();
    addTearDown(ctrl.dispose);
    ctrl.tapPlayerCard('batons-7');
    ctrl.tapPlayerCard('batons-7');
    expect(ctrl.game.hands[Player.player]!.map((c) => c.id),
        isNot(contains('batons-7')));
    expect(ctrl.game.table.map((c) => c.id), contains('batons-7'));
  });

  test('zone Jeter : jette la carte choisie', () {
    final ctrl = _ctrl();
    addTearDown(ctrl.dispose);
    ctrl.tapPlayerCard('batons-7');
    ctrl.discardManual();
    expect(ctrl.manualCardId, isNull);
    expect(ctrl.game.table.map((c) => c.id), contains('batons-7'));
  });

  test('sans carte choisie, la zone Jeter ne fait rien', () {
    final ctrl = _ctrl();
    addTearDown(ctrl.dispose);
    ctrl.discardManual();
    expect(ctrl.game.table.length, 1);
  });
}
