import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/deal_sync.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/features/domino/online/domino_online_session.dart';

/// Donne en mémoire partagée par les deux appareils.
class _MemoryDealStore implements DealStore {
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final Map<String, DealRecord> records = {};

  @override
  Stream<void> get changes => _changes.stream;

  void notify() => _changes.add(null);

  Future<void> close() => _changes.close();

  @override
  Future<void> putCommitment(String playerId, String commitment) async {
    final old = records[playerId];
    records[playerId] = DealRecord(commitment: commitment, seed: old?.seed);
  }

  @override
  Future<void> putSeed(String playerId, String seedHex) async {
    final old = records[playerId];
    records[playerId] = DealRecord(commitment: old?.commitment, seed: seedHex);
  }

  @override
  Future<Map<String, DealRecord>> readAll() async => Map.of(records);
}

/// Coups en mémoire partagés par les deux appareils.
class _MemoryMoveStore implements DominoMoveStore {
  final List<DominoMoveRecord> moves = [];

  @override
  Future<void> append(DominoMoveRecord move) async => moves.add(move);

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) {
    return const Stream<List<DominoMoveRecord>>.empty();
  }
}

const List<String> _players = ['alice', 'bob'];

void main() {
  test('deux appareils démarrent avec la même manche', () async {
    final deals = _MemoryDealStore();
    addTearDown(deals.close);
    final moves = _MemoryMoveStore();

    final pendingAlice = startOnlineDomino(
      dealStore: deals,
      moveStore: moves,
      myUid: 'alice',
      players: _players,
    );
    final pendingBob = startOnlineDomino(
      dealStore: deals,
      moveStore: moves,
      myUid: 'bob',
      players: _players,
    );
    await Future<void>.delayed(Duration.zero);
    for (var i = 0; i < 3; i++) {
      deals.notify();
      await Future<void>.delayed(Duration.zero);
    }
    final alice = await pendingAlice;
    final bob = await pendingBob;

    expect(alice.roomState.hands, equals(bob.roomState.hands));
    expect(alice.roomState.boneyard.length, 14);
    expect(alice.roomState.targetScore, 50);
  });

  test(
    'la présence démarre après la donne et le départ est branché (#2241)',
    () async {
      final deals = _MemoryDealStore();
      addTearDown(deals.close);
      final moves = _MemoryMoveStore();
      var joined = 0;
      var left = 0;

      final pendingAlice = startOnlineDomino(
        dealStore: deals,
        moveStore: moves,
        myUid: 'alice',
        players: _players,
        join: () async => joined++,
        leave: () async => left++,
      );
      final pendingBob = startOnlineDomino(
        dealStore: deals,
        moveStore: moves,
        myUid: 'bob',
        players: _players,
      );
      // La donne n’est pas encore relue : la présence n’est pas publiée.
      expect(joined, 0);
      await Future<void>.delayed(Duration.zero);
      for (var i = 0; i < 3; i++) {
        deals.notify();
        await Future<void>.delayed(Duration.zero);
      }
      final alice = await pendingAlice;
      await pendingBob;

      expect(joined, 1);
      await alice.stop();
      expect(left, 1);
    },
  );
}
