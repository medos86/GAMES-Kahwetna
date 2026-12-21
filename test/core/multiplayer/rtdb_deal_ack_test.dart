import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/round_ack_sync.dart';
import 'package:kahwetne/core/multiplayer/rtdb_deal_store.dart';

import 'fake_rtdb_move_db.dart';

void main() {
  group('chemins RTDB donne et accords (#2123)', () {
    test('la donne est sous deal/{code}, les accords sous acks/{code}', () {
      expect(rtdbDealPath('ABC123'), 'deal/ABC123');
      expect(rtdbAcksPath('ABC123'), 'acks/ABC123');
    });
  });

  group('decodeRtdbDeal (#2123)', () {
    test('sans donnée, renvoie une donne vide', () {
      expect(decodeRtdbDeal(null), isEmpty);
    });

    test('lit l engagement et la graine de chaque joueur', () {
      final raw = <Object?, Object?>{
        'alice': {'commitment': 'abc'},
        'bob': {'commitment': 'def', 'seed': 'ff00'},
      };
      final deal = decodeRtdbDeal(raw);
      expect(deal['alice']?.commitment, 'abc');
      expect(deal['alice']?.seed, isNull);
      expect(deal['bob']?.seed, 'ff00');
    });

    test('ignore les entrées qui ne sont pas des données', () {
      final raw = <Object?, Object?>{
        'alice': 'texte',
        'bob': {'commitment': 'def'},
      };
      expect(decodeRtdbDeal(raw).keys, ['bob']);
    });
  });

  group('decodeRtdbAcks (#2123)', () {
    test('ne garde que les accords de la manche demandée', () {
      final raw = <Object?, Object?>{
        '1_alice': {'round': 1, 'playerId': 'alice'},
        '1_bob': {'round': 1, 'playerId': 'bob'},
        '2_alice': {'round': 2, 'playerId': 'alice'},
      };
      expect(decodeRtdbAcks(raw, 1), {'alice', 'bob'});
      expect(decodeRtdbAcks(raw, 2), {'alice'});
    });

    test('ignore un accord mal formé', () {
      final raw = <Object?, Object?>{
        '1_alice': {'round': 'un', 'playerId': 'alice'},
        '1_bob': {'round': 1, 'playerId': 'bob'},
      };
      expect(decodeRtdbAcks(raw, 1), {'bob'});
    });

    test('sans donnée, aucun accord', () {
      expect(decodeRtdbAcks(null, 1), isEmpty);
    });
  });

  group('RtdbDealStore (#2123)', () {
    test('l engagement est ajouté sans effacer la donne', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbDealStore(db: db, roomCode: 'ABC123');
      await store.putCommitment('alice', 'abc');
      expect(db.updated['deal/ABC123/alice'], {'commitment': 'abc'});
    });

    test('la graine est ajoutée au chemin du joueur', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbDealStore(db: db, roomCode: 'ABC123');
      await store.putSeed('bob', 'ff00');
      expect(db.updated['deal/ABC123/bob'], {'seed': 'ff00'});
    });

    test('readAll lit la donne courante une fois', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbDealStore(db: db, roomCode: 'ABC123');
      final next = store.readAll();
      db.valueCtrl.add({
        'alice': {'commitment': 'abc'},
      });
      final deal = await next;
      expect(deal['alice']?.commitment, 'abc');
      expect(db.lastPath, 'deal/ABC123');
    });

    test('changes émet à chaque changement de la donne', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbDealStore(db: db, roomCode: 'ABC123');
      final count = store.changes.take(2).toList();
      db.valueCtrl.add(null);
      db.valueCtrl.add({
        'alice': {'commitment': 'abc'},
      });
      expect((await count).length, 2);
    });
  });

  group('RtdbRoundAckStore (#2123)', () {
    test('l accord est écrit à acks/{code}/{manche}_{joueur}', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbRoundAckStore(db: db, roomCode: 'ABC123');
      await store.publish(const RoundAckRecord(round: 2, playerId: 'alice'));
      const expected = {'round': 2, 'playerId': 'alice'};
      expect(db.written['acks/ABC123/2_alice'], expected);
    });

    test('watchAcks renvoie les joueurs de la manche demandée', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbRoundAckStore(db: db, roomCode: 'ABC123');
      final next = store.watchAcks(1).first;
      db.valueCtrl.add({
        '1_alice': {'round': 1, 'playerId': 'alice'},
        '2_bob': {'round': 2, 'playerId': 'bob'},
      });
      expect(await next, {'alice'});
    });
  });
}
