import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/deal_flow.dart';
import 'package:kahwetne/core/multiplayer/deal_sync.dart';

/// Salle partagée en mémoire : les deux joueurs lisent et écrivent la même donne.
class _SharedRoom implements DealStore {
  final Map<String, DealRecord> records = {};

  @override
  Stream<void> get changes => const Stream<void>.empty();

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

void main() {
  const players = ['a', 'b'];
  final cards = List.generate(40, (i) => i);

  DealFlow<int> flowFor(String me, _SharedRoom room) {
    return DealFlow<int>(
      sync: DealSync(store: room, myId: me),
      store: room,
      playerIds: players,
      cards: cards,
    );
  }

  group('Donne équitable : étapes (#1558)', () {
    test('pas de donne tant que l\'autre n\'a pas engagé', () async {
      final room = _SharedRoom();
      final a = flowFor('a', room);
      expect(await a.advance(), isNull);
      expect(room.records['a']?.seed, isNull);
    });

    test('deux joueurs : même donne une fois les deux engagés', () async {
      final room = _SharedRoom();
      final a = flowFor('a', room);
      final b = flowFor('b', room);
      await a.advance();
      await b.advance();
      final deckA = await a.advance();
      final deckB = await b.advance();
      expect(deckA, isNotNull);
      expect(deckA, deckB);
      expect(deckA!.toSet(), cards.toSet());
    });

    test('révélation après engagement de tous', () async {
      final room = _SharedRoom();
      final a = flowFor('a', room);
      final b = flowFor('b', room);
      await a.advance();
      await a.advance();
      expect(room.records['a']?.seed, isNull);
      await b.advance();
      expect(room.records['b']?.commitment, isNotNull);
      await a.advance();
      expect(room.records['a']?.seed, isNotNull);
    });

    test('appels répétés : une seule graine', () async {
      final room = _SharedRoom();
      final a = flowFor('a', room);
      final b = flowFor('b', room);
      await a.advance();
      await b.advance();
      await a.advance();
      final seedBefore = room.records['a']?.seed;
      await a.advance();
      expect(room.records['a']?.seed, seedBefore);
    });
  });
}
