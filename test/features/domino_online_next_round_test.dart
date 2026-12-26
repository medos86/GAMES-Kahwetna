import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

class _Store implements DominoMoveStore {
  @override
  Future<void> append(DominoMoveRecord move) async {}

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) =>
      const Stream<List<DominoMoveRecord>>.empty();
}

DominoOnlineMatch _match(String uid, DominoState state) => DominoOnlineMatch(
      store: _Store(),
      myUid: uid,
      players: const ['alice', 'bob'],
      state: state,
    );

/// Manche finie, gagnée par la seconde place.
DominoState _finished() =>
    dominoRoundFromDeck(dominoOrderedDeck(), targetScore: 50).copyWith(
      roundWinner: Player.opponent,
      scores: {Player.player: 0, Player.opponent: 12},
    );

void main() {
  test('les deux appareils reçoivent la même manche suivante (#2080)', () {
    final alice = _match('alice', _finished())..nextRound();
    final bob = _match('bob', _finished())..nextRound();

    expect(alice.roomState.round, 2);
    expect(alice.roomState.turn, Player.opponent);
    expect(alice.roomState.scores[Player.opponent], 12);
    expect(alice.roomState.hands, equals(bob.roomState.hands));
    expect(alice.roomState.boneyard, equals(bob.roomState.boneyard));
  });

  test('un coup arrivé avant « Manche suivante » est gardé puis joué', () {
    final bob = _match('bob', _finished())..nextRound();
    final tile = bob.roomState.hands[Player.opponent]!.first;
    final alice = _match('alice', _finished());

    alice.receive([
      DominoMoveRecord(
        index: 0,
        playerId: 'bob',
        kind: 'play',
        tileId: tile.id,
        side: 'right',
      ),
    ]);
    expect(alice.applied, 0);

    alice.nextRound();
    expect(alice.applied, 1);
    expect(alice.roomState.chain.single.id, tile.id);
  });

  test('sans manche finie, rien ne change', () {
    final start = dominoRoundFromDeck(dominoOrderedDeck(), targetScore: 50);
    final match = _match('alice', start)..nextRound();

    expect(match.roomState.round, 1);
  });
}
