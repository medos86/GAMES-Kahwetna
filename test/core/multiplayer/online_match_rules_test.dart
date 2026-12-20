// OnlineMatch valide les coups via des règles injectables (#2045).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/chkobba_online_rules.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/online_game_rules.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

/// Salle en mémoire : les coups écrits ne sont pas relus ici.
class _SilentStore implements MoveStore {
  @override
  Future<void> append(MoveRecord move) async {}

  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) =>
      Stream<List<MoveRecord>>.empty();
}

/// Règles qui refusent tout et comptent leurs appels.
class _RefuseAllRules
    implements
        OnlineGameRules<ChkobbaState, ChkobbaMove, MoveRejection,
            ChkobbaMoveResult> {
  int calls = 0;

  @override
  MoveRejection? validate(ChkobbaState state, ChkobbaMove move) {
    calls++;
    return MoveRejection.illegalCapture;
  }

  @override
  ChkobbaMoveResult apply(ChkobbaState state, ChkobbaMove move) =>
      throw UnimplementedError('refusé : jamais appliqué');

  @override
  ChkobbaState stateOf(ChkobbaMoveResult result) => result.state;

  @override
  bool isOver(ChkobbaState state) => false;
}

OnlineMatch _match(
    OnlineGameRules<ChkobbaState, ChkobbaMove, MoveRejection,
            ChkobbaMoveResult>?
        rules) {
  final state = newMatch();
  return OnlineMatch(
    store: _SilentStore(),
    myUid: 'alice',
    seats: {'alice': Player.player, 'bob': Player.opponent},
    state: state,
    rules: rules ?? chkobbaOnlineRules,
  );
}

void main() {
  test('play passe par les règles injectées et renvoie leur refus', () async {
    final rules = _RefuseAllRules();
    final match = _match(rules);
    final card = match.state.hands[Player.player]!.first.id;

    final rejection = await match.play(card, const []);

    expect(rejection, MoveRejection.illegalCapture);
    expect(rules.calls, 1);
  });

  test('sans règles fournies, la Chkobba accepte une pose légale', () async {
    final match = _match(null);
    final card = match.state.hands[Player.player]!.first.id;

    expect(await match.play(card, const []), isNull);
  });
}
