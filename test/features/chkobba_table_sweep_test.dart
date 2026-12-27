import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_board_logic.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Issue #2250 : le tapis est ramassé avant le tableau de fin de manche.
void main() {
  test('le dernier preneur reçoit le tapis, puis le décompte suit', () {
    fakeAsync((async) {
      final start = newMatch(targetScore: 11, random: () => 0.5);
      final left = start.table;
      expect(left, isNotEmpty);
      final ctrl = ChkobbaController(
        targetScore: 11,
        level: AiLevel.facile,
        initialState: start.copyWith(
          hands: {Player.player: [], Player.opponent: []},
          deck: [],
          lastCapturer: Player.opponent,
        ),
      );
      ctrl.startFresh();

      async.elapse(chkobbaSweepDelay);
      expect(ctrl.game.table, isEmpty);
      expect(
        ctrl.game.won[Player.opponent]!.map((c) => c.id),
        containsAll(left.map((c) => c.id)),
      );
      expect(ctrl.roundSummary, isNull);

      async.elapse(const Duration(milliseconds: 1500));
      expect(ctrl.roundSummary, isNotNull);
      ctrl.dispose();
    });
  });
}
