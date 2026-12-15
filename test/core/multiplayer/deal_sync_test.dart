import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/deal_sync.dart';
import 'package:kahwetne/core/multiplayer/fair_deal.dart';

/// Salle en mémoire : même rôle que la sous-collection deal/ dans Firestore.
class _MemoryDealStore implements DealStore {
  @override
  Stream<void> get changes => const Stream<void>.empty();

  final Map<String, DealRecord> records = {};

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

List<int> _deck() => List<int>.generate(32, (i) => i);

void main() {
  group('Donne dans une salle complète (#1345)', () {
    test('deux joueurs : même donne à la fin', () async {
      final store = _MemoryDealStore();
      final alice = DealSync(store: store, myId: 'alice');
      final bob = DealSync(store: store, myId: 'bob');
      const players = ['alice', 'bob'];

      await alice.commit(random: Random(1));
      await bob.commit(random: Random(2));
      expect(await alice.deck(playerIds: players, cards: _deck()), isNull);

      await alice.reveal();
      expect(await bob.deck(playerIds: players, cards: _deck()), isNull);

      await bob.reveal();
      final fromAlice = await alice.deck(playerIds: players, cards: _deck());
      final fromBob = await bob.deck(playerIds: players, cards: _deck());
      expect(fromAlice, isNotNull);
      expect(fromAlice, equals(fromBob));
      expect([...fromAlice!]..sort(), _deck());
    });

    test('la donne suit fairShuffle', () async {
      final store = _MemoryDealStore();
      final alice = DealSync(store: store, myId: 'alice');
      final bob = DealSync(store: store, myId: 'bob');
      await alice.commit(random: Random(3));
      await bob.commit(random: Random(4));
      await alice.reveal();
      await bob.reveal();

      final records = await store.readAll();
      final seeds = {for (final e in records.entries) e.key: e.value.seed!};
      final expected = fairShuffle(_deck(), seeds);
      expect(
        await alice.deck(playerIds: const ['alice', 'bob'], cards: _deck()),
        expected,
      );
    });
  });

  group('Graine altérée ou sans engagement (#1345)', () {
    test('une graine différente de l\'engagement est refusée', () async {
      final store = _MemoryDealStore();
      final alice = DealSync(store: store, myId: 'alice');
      final bob = DealSync(store: store, myId: 'bob');
      await alice.commit(random: Random(5));
      await bob.commit(random: Random(6));
      await alice.reveal();
      // Bob remplace sa graine après avoir vu celle d'Alice.
      await store.putSeed('bob', newSeedHex(random: Random(99)));

      await expectLater(
        alice.deck(playerIds: const ['alice', 'bob'], cards: _deck()),
        throwsStateError,
      );
    });

    test('révélation sans engagement : refusée', () async {
      final store = _MemoryDealStore();
      await store.putSeed('bob', newSeedHex(random: Random(7)));
      final alice = DealSync(store: store, myId: 'alice');
      await alice.commit(random: Random(8));

      await expectLater(
        alice.deck(playerIds: const ['alice', 'bob'], cards: _deck()),
        throwsStateError,
      );
    });

    test('révéler sans avoir engagé sa graine : refusé', () async {
      final alice = DealSync(store: _MemoryDealStore(), myId: 'alice');
      await expectLater(alice.reveal(), throwsStateError);
    });

    test('un joueur qui n\'a pas encore révélé : pas de donne', () async {
      final store = _MemoryDealStore();
      final alice = DealSync(store: store, myId: 'alice');
      final bob = DealSync(store: store, myId: 'bob');
      await alice.commit(random: Random(9));
      await bob.commit(random: Random(10));
      await alice.reveal();
      expect(
        await alice.deck(playerIds: const ['alice', 'bob'], cards: _deck()),
        isNull,
      );
    });
  });
}
