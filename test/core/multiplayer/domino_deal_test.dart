import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/deal_sync.dart';
import 'package:kahwetne/core/multiplayer/domino_deal.dart';
import 'package:kahwetne/core/multiplayer/fair_deal.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

/// Salle en mémoire : même rôle que la sous-collection deal/ dans Firestore.
class _MemoryDealStore implements DealStore {
  final StreamController<void> _changes = StreamController<void>.broadcast();
  final Map<String, DealRecord> records = {};

  @override
  Stream<void> get changes => _changes.stream;

  /// Simule une écriture dans la salle : chaque appareil relit la donne.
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

const List<String> _players = ['alice', 'bob'];

void main() {
  group('pioche de dominos (#2078)', () {
    test('les 28 pierres sont distinctes et complètes', () {
      final ids = dominoOrderedDeck().map((t) => t.id).toList();

      expect(ids.toSet(), hasLength(28));
      expect(ids.first, '0-0');
      expect(ids.last, '6-6');
    });

    test('7 pierres à chacun, le reste en pioche', () {
      final tiles = dominoOrderedDeck();
      final state = dominoRoundFromDeck(tiles, targetScore: 50);

      expect(state.hands[Player.player]!.map((t) => t.id).toList(),
          tiles.sublist(0, 7).map((t) => t.id).toList());
      expect(state.hands[Player.opponent]!.map((t) => t.id).toList(),
          tiles.sublist(7, 14).map((t) => t.id).toList());
      expect(state.boneyard.map((t) => t.id).toList(),
          tiles.sublist(14).map((t) => t.id).toList());
      expect(state.boneyard, hasLength(14));
    });

    test('newDominoRound reste identique pour une même suite de hasards', () {
      final a = newDominoRound(targetScore: 50, random: Random(9).nextDouble);
      final b = newDominoRound(targetScore: 50, random: Random(9).nextDouble);

      expect(b.hands[Player.player]!.map((t) => t.id).toList(),
          a.hands[Player.player]!.map((t) => t.id).toList());
      expect(b.boneyard.map((t) => t.id).toList(),
          a.boneyard.map((t) => t.id).toList());
    });
  });

  group('donne équitable entre deux appareils (#2078)', () {
    test('les deux appareils reçoivent la même pioche et les mêmes mains',
        () async {
      final store = _MemoryDealStore();
      addTearDown(store.close);

      final pendingAlice = startOnlineDominoRound(
        store: store,
        myUid: 'alice',
        players: _players,
        targetScore: 50,
      );
      final pendingBob = startOnlineDominoRound(
        store: store,
        myUid: 'bob',
        players: _players,
        targetScore: 50,
      );
      // Les deux engagements sont écrits ; les révélations suivent.
      await Future<void>.delayed(Duration.zero);
      for (var i = 0; i < 3; i++) {
        store.notify();
        await Future<void>.delayed(Duration.zero);
      }
      final fromAlice = await pendingAlice;
      final fromBob = await pendingBob;

      expect(fromAlice.hands, equals(fromBob.hands));
      expect(fromAlice.boneyard.map((t) => t.id).toList(),
          fromBob.boneyard.map((t) => t.id).toList());
      final everyTile = [
        ...fromAlice.hands[Player.player]!,
        ...fromAlice.hands[Player.opponent]!,
        ...fromAlice.boneyard,
      ].map((t) => t.id).toList()
        ..sort();
      final expected = dominoOrderedDeck().map((t) => t.id).toList()..sort();
      expect(everyTile, expected);
    });

    test('sans révélation de l\'autre joueur, la donne n\'est pas prête',
        () async {
      final store = _MemoryDealStore();
      addTearDown(store.close);

      await expectLater(
        startOnlineDominoRound(
          store: store,
          myUid: 'alice',
          players: _players,
          targetScore: 50,
          timeout: const Duration(milliseconds: 20),
        ),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('une graine différente de l\'engagement est refusée', () async {
      final store = _MemoryDealStore();
      addTearDown(store.close);
      final alice = DealSync(store: store, myId: 'alice');
      final bob = DealSync(store: store, myId: 'bob');
      await alice.commit(random: Random(1));
      await bob.commit(random: Random(2));
      await alice.reveal();
      // Bob change sa graine après avoir vu celle d'Alice.
      await store.putSeed('bob', newSeedHex(random: Random(99)));

      final records = await store.readAll();
      expect(
        () => shuffleFromRecords(
          playerIds: _players,
          records: records,
          deck: dominoOrderedDeck(),
        ),
        throwsStateError,
      );
    });
  });
}
