import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/rtdb_move_store.dart';

/// Faux accès RTDB : enregistre les écritures et pilote le flux à la main.
class FakeRtdbMoveDb implements RtdbMoveDb {
  final Map<String, Map<String, dynamic>> written = {};
  final StreamController<Map<Object?, Object?>?> controller =
      StreamController.broadcast();
  String? lastPath;
  String? lastStartAtKey;

  @override
  Future<void> set(String path, Map<String, dynamic> value) async {
    written[path] = value;
  }

  @override
  Stream<Map<Object?, Object?>?> watch(String path, {String? startAtKey}) {
    lastPath = path;
    lastStartAtKey = startAtKey;
    return controller.stream;
  }
}

Map<String, dynamic> moveJson(int index, {List<String>? tableIds}) => {
      'index': index,
      'playerId': 'p$index',
      'cardId': 'c$index',
      'tableIds': tableIds,
      'auto': false,
    };

void main() {
  group('chemins RTDB (#2123)', () {
    test('les coups d une salle sont sous moves/{code}', () {
      expect(rtdbMovesPath('ABC123'), 'moves/ABC123');
    });

    test('la clé d un coup est sur 6 chiffres, triable', () {
      expect(rtdbMoveKey(3), '000003');
      expect(rtdbMoveKey(42), '000042');
      expect(rtdbMoveKey(2).compareTo(rtdbMoveKey(10)) < 0, isTrue);
    });
  });

  group('decodeRtdbMoves (#2123)', () {
    test('sans donnée, renvoie une liste vide', () {
      expect(decodeRtdbMoves(null, 0), isEmpty);
    });

    test('trie les coups par index', () {
      final raw = <Object?, Object?>{
        '000002': moveJson(2),
        '000000': moveJson(0),
        '000001': moveJson(1),
      };
      final moves = decodeRtdbMoves(raw, 0);
      expect([for (final m in moves) m.index], [0, 1, 2]);
    });

    test('ignore les coups d index inférieur à from (#1691)', () {
      final raw = <Object?, Object?>{
        '000000': moveJson(0),
        '000001': moveJson(1),
        '000002': moveJson(2),
      };
      final moves = decodeRtdbMoves(raw, 1);
      expect([for (final m in moves) m.index], [1, 2]);
    });

    test('un coup sans carte prise (tableIds absent en RTDB) est relu', () {
      final raw = <Object?, Object?>{'000000': moveJson(0)};
      final moves = decodeRtdbMoves(raw, 0);
      expect(moves.single.tableIds, isEmpty);
      expect(moves.single.cardId, 'c0');
    });

    test('ignore une entrée mal formée sans faire échouer le flux', () {
      final raw = <Object?, Object?>{
        '000000': moveJson(0),
        '000001': {'index': 'pas un entier'},
        '000002': 'pas une map',
      };
      final moves = decodeRtdbMoves(raw, 0);
      expect([for (final m in moves) m.index], [0]);
    });
  });

  group('RtdbMoveStore (#2123)', () {
    test('append écrit le coup à moves/{code}/{index}', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbMoveStore(db: db, roomCode: 'ABC123');
      await store.append(
        const MoveRecord(
          index: 3,
          playerId: 'p1',
          cardId: 'c3',
          tableIds: ['t1'],
        ),
      );
      expect(db.written.keys, ['moves/ABC123/000003']);
      expect(db.written['moves/ABC123/000003']!['cardId'], 'c3');
    });

    test('watchMovesFrom écoute depuis la clé de l index demandé', () {
      final db = FakeRtdbMoveDb();
      final store = RtdbMoveStore(db: db, roomCode: 'ABC123');
      store.watchMovesFrom(2);
      expect(db.lastPath, 'moves/ABC123');
      expect(db.lastStartAtKey, '000002');
    });

    test('watchMovesFrom renvoie les coups décodés et filtrés', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbMoveStore(db: db, roomCode: 'ABC123');
      final next = store.watchMovesFrom(1).first;
      db.controller.add({
        '000000': moveJson(0),
        '000001': moveJson(1),
        '000002': moveJson(2),
      });
      final moves = await next;
      expect([for (final m in moves) m.index], [1, 2]);
    });
  });
}
