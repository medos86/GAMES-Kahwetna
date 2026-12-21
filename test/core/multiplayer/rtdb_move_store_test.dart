import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/core/multiplayer/move_sync.dart';
import 'package:kahwetne/core/multiplayer/reveal_sync.dart';
import 'package:kahwetne/core/multiplayer/rtdb_move_store.dart';

/// Faux accès RTDB : enregistre les écritures et pilote les flux à la main.
class FakeRtdbMoveDb implements RtdbMoveDb {
  final Map<String, Map<String, dynamic>> written = {};
  final List<String> removed = [];
  final StreamController<Map<Object?, Object?>?> childrenCtrl =
      StreamController.broadcast();
  final StreamController<Object?> valueCtrl = StreamController.broadcast();
  String? lastPath;
  String? lastStartAtKey;

  @override
  Future<void> set(String path, Map<String, dynamic> value) async {
    written[path] = value;
  }

  @override
  Future<void> remove(String path) async {
    removed.add(path);
  }

  @override
  Stream<Map<Object?, Object?>?> watchChildren(
    String path, {
    String? startAtKey,
  }) {
    lastPath = path;
    lastStartAtKey = startAtKey;
    return childrenCtrl.stream;
  }

  @override
  Stream<Object?> watchValue(String path) {
    lastPath = path;
    return valueCtrl.stream;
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

    test('la révélation d une salle est sous reveal/{code}', () {
      expect(rtdbRevealPath('ABC123'), 'reveal/ABC123');
    });

    test('la clé d un coup est sur 6 chiffres, triable', () {
      expect(rtdbMoveKey(3), '000003');
      expect(rtdbMoveKey(42), '000042');
      expect(rtdbMoveKey(2).compareTo(rtdbMoveKey(10)) < 0, isTrue);
    });

    test('les flags RTDB sont désactivés par défaut (#2123)', () {
      expect(kRtdbChkobbaMoves, isFalse);
      expect(kRtdbDominoMoves, isFalse);
    });

    test('les coups de Domino sont sous domino_moves/{code}', () {
      expect(rtdbDominoMovesPath('ABC123'), 'domino_moves/ABC123');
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

  group('decodeRtdbDominoMoves (#2123)', () {
    test('trie et filtre les coups de Domino', () {
      final raw = <Object?, Object?>{
        '000001': {'index': 1, 'playerId': 'p1', 'kind': 'pass'},
        '000000': {
          'index': 0,
          'playerId': 'p2',
          'kind': 'play',
          'tileId': '3-4',
          'side': 'left',
        },
      };
      final moves = decodeRtdbDominoMoves(raw, 0);
      expect([for (final m in moves) m.index], [0, 1]);
      expect(moves.first.side, 'left');
      expect(moves.last.tileId, isNull);
    });

    test('ignore un coup de Domino mal formé', () {
      final raw = <Object?, Object?>{
        '000000': {'index': 0, 'playerId': 'p1'},
      };
      expect(decodeRtdbDominoMoves(raw, 0), isEmpty);
    });
  });

  group('decodeRtdbReveal (#2123)', () {
    test('absent ou mal formé : pas de révélation', () {
      expect(decodeRtdbReveal(null), isNull);
      expect(decodeRtdbReveal('texte'), isNull);
      expect(decodeRtdbReveal({'index': 'x'}), isNull);
    });

    test('une révélation valide est décodée', () {
      final reveal = decodeRtdbReveal({
        'index': 4,
        'playerId': 'p1',
        'cardId': 'c4',
      });
      expect(reveal?.index, 4);
      expect(reveal?.cardId, 'c4');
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
      db.childrenCtrl.add({
        '000000': moveJson(0),
        '000001': moveJson(1),
        '000002': moveJson(2),
      });
      final moves = await next;
      expect([for (final m in moves) m.index], [1, 2]);
    });

    test('publish(null) efface la révélation', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbMoveStore(db: db, roomCode: 'ABC123');
      await store.publish(null);
      expect(db.removed, ['reveal/ABC123']);
    });

    test('publish écrit la révélation à reveal/{code}', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbMoveStore(db: db, roomCode: 'ABC123');
      await store.publish(
        const RevealRecord(index: 2, playerId: 'p1', cardId: 'c2'),
      );
      expect(db.written['reveal/ABC123']!['index'], 2);
    });

    test('watchReveal décode la révélation reçue', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbMoveStore(db: db, roomCode: 'ABC123');
      final next = store.watchReveal().first;
      db.valueCtrl.add({'index': 2, 'playerId': 'p1', 'cardId': 'c2'});
      expect((await next)?.cardId, 'c2');
    });

    test('watchOnline suit la connexion RTDB', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbMoveStore(db: db, roomCode: 'ABC123');
      final next = store.watchOnline().take(2).toList();
      db.valueCtrl.add(false);
      db.valueCtrl.add(true);
      expect(await next, [false, true]);
      expect(db.lastPath, '.info/connected');
    });
  });

  group('RtdbDominoMoveStore (#2123)', () {
    test('append écrit le coup à domino_moves/{code}/{index}', () async {
      final db = FakeRtdbMoveDb();
      final store = RtdbDominoMoveStore(db: db, roomCode: 'ABC123');
      await store.append(
        const DominoMoveRecord(index: 5, playerId: 'p1', kind: 'draw'),
      );
      expect(db.written.keys, ['domino_moves/ABC123/000005']);
      expect(db.written['domino_moves/ABC123/000005']!['kind'], 'draw');
    });

    test('watchMovesFrom écoute depuis la clé demandée', () {
      final db = FakeRtdbMoveDb();
      final store = RtdbDominoMoveStore(db: db, roomCode: 'ABC123');
      store.watchMovesFrom(3);
      expect(db.lastPath, 'domino_moves/ABC123');
      expect(db.lastStartAtKey, '000003');
    });
  });
}
