// Synchronisation générique (#2361) : rejeu, ordre, doublons, tour et reprise.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/game_sync.dart';
import 'package:kahwetne/core/multiplayer/move_envelope.dart';
import 'package:kahwetne/core/multiplayer/online_game_rules.dart';

/// Jeu jouet : chacun ajoute un nombre à son tour ; à 100, la manche attend.
class _Count {
  const _Count(this.turn, this.total, this.history);

  final int turn;
  final int total;
  final List<String> history;
}

class _CountRules extends SeatGameRules<_Count> {
  const _CountRules();

  @override
  int? turnOf(_Count state) => state.turn;

  @override
  bool isWaiting(_Count state) => state.total >= 100;

  @override
  String? validate(_Count state, MoveEnvelope move) {
    final n = move.payload['n'];
    return move.kind == 'add' && n is int && n > 0 ? null : 'coup illégal';
  }

  @override
  _Count apply(_Count state, MoveEnvelope move) => _Count(
        (state.turn + 1) % 4,
        state.total + (move.payload['n'] as int),
        [...state.history, '${move.seat}:${move.payload['n']}'],
      );

  @override
  bool isOver(_Count state) => false;
}

/// Salle en mémoire : un index ne s'écrit qu'une fois, comme les règles RTDB.
class _Room implements MoveEnvelopeStore {
  final Map<int, Map<String, dynamic>> moves = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  bool offline = false;

  @override
  Future<void> append(MoveEnvelope move) async {
    if (offline || moves.containsKey(move.index)) {
      throw StateError('écriture refusée');
    }
    moves[move.index] = move.toJson();
    _changes.add(null);
  }

  @override
  Stream<List<MoveEnvelope>> watchMovesFrom(int index) {
    List<MoveEnvelope> later() => [
          for (final e in moves.entries)
            if (e.key >= index) MoveEnvelope.fromJson(e.value),
        ];
    late StreamController<List<MoveEnvelope>> out;
    StreamSubscription<void>? sub;
    out = StreamController<List<MoveEnvelope>>(
      onListen: () {
        out.add(later());
        sub = _changes.stream.listen((_) => out.add(later()));
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }
}

const _players = ['a', 'b', 'c', 'd'];
const _start = _Count(0, 0, []);

GameSync<_Count> _sync(
  _Room room,
  String uid, {
  List<String?> players = _players,
  String? hostId,
}) =>
    GameSync<_Count>(
      rules: const _CountRules(),
      store: room,
      players: players,
      myUid: uid,
      initial: _start,
      hostId: hostId,
    );

MoveEnvelope _add(int index, int seat, int n, {String? by}) => MoveEnvelope(
      index: index,
      playerId: by ?? _players[seat],
      seat: seat,
      kind: 'add',
      payload: {'n': n},
    );

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('enveloppe : aller-retour JSON, détail vide compris', () {
    final back = MoveEnvelope.fromJson(_add(3, 1, 5).toJson());
    expect(back.index, 3);
    expect(back.seat, 1);
    expect(back.payload, {'n': 5});
    const pass = MoveEnvelope(index: 0, playerId: 'a', seat: 0, kind: 'pass');
    expect(MoveEnvelope.fromJson(pass.toJson()).payload, isEmpty);
  });

  test('enveloppe mal formée refusée', () {
    final good = _add(0, 0, 1).toJson();
    for (final bad in [
      {...good, 'index': -1},
      {...good, 'seat': 'x'},
      {...good, 'payload': '[1]'},
      {...good, 'payload': '{'},
      {...good}..remove('kind'),
    ]) {
      expect(() => MoveEnvelope.fromJson(bad), throwsFormatException);
    }
  });

  test('quatre clients rejouent les mêmes coups et ont le même état', () async {
    final room = _Room();
    final clients = [for (final uid in _players) _sync(room, uid)..start()];
    for (var i = 0; i < 12; i++) {
      expect(await clients[i % 4].play('add', payload: {'n': i + 1}), isNull);
      await _settle();
    }
    for (final client in clients) {
      expect(client.applied, 12);
      expect(client.state.total, 78);
      expect(client.state.history, clients.first.state.history);
    }
    for (final client in clients) {
      await client.stop();
    }
  });

  test('hors ordre : un trou attend ; les doublons sont ignorés', () {
    final sync = _sync(_Room(), 'a');
    sync.receive([_add(1, 1, 2)]);
    expect(sync.applied, 0);
    sync.receive([_add(1, 1, 2), _add(0, 0, 1)]);
    expect(sync.applied, 2);
    sync.receive([_add(0, 0, 1), _add(1, 1, 2)]);
    expect(sync.state.total, 3);
  });

  test('coup hors tour, d\'un autre siège ou illégal refusé', () async {
    final sync = _sync(_Room(), 'b');
    expect(await sync.play('add', payload: {'n': 1}), 'hors tour');
    expect(await sync.play('add', payload: {'n': 1}, seat: 0), isNotNull);

    final refused = <String>[];
    sync.onIllegal = (_, reason) => refused.add(reason);
    sync.receive([_add(0, 0, 1, by: 'b')]);
    sync.receive([_add(0, 1, 1)]);
    sync.receive([_add(0, 0, -1)]);
    expect(refused, ['siège d\'un autre joueur', 'hors tour', 'coup illégal']);
    expect(sync.applied, 0);
  });

  test('un bot n\'est joué que par un joueur de la table', () async {
    final room = _Room();
    const players = [null, 'b', null, 'd'];
    final stranger = _sync(room, 'z', players: players, hostId: 'b');
    final guest = _sync(room, 'd', players: players, hostId: 'b');
    expect(await stranger.play('add', payload: {'n': 1}, seat: 0), isNotNull);
    expect(await guest.play('add', payload: {'n': 1}, seat: 0), isNull);
  });

  test('envoi échoué : l\'état revient en arrière', () async {
    final room = _Room()..offline = true;
    final sync = _sync(room, 'a');
    var rolledBack = false;
    sync.onRolledBack = () => rolledBack = true;
    await expectLater(sync.play('add', payload: {'n': 1}), throwsStateError);
    expect(sync.applied, 0);
    expect(sync.state.total, 0);
    expect(rolledBack, isTrue);
  });

  test('index déjà pris : retour en arrière puis coup gagnant rejoué',
      () async {
    final room = _Room();
    final sync = _sync(room, 'a')..start();
    await _settle();
    // Un autre appareil du même joueur a écrit l'index 0 avant nous.
    room.moves[0] = _add(0, 0, 7).toJson();
    await expectLater(sync.play('add', payload: {'n': 1}), throwsStateError);
    await _settle();
    expect(sync.state.total, 7);
    expect(sync.applied, 1);
    await sync.stop();
  });

  test('reconnexion : un nouvel écouteur rattrape toute la partie', () async {
    final room = _Room();
    final a = _sync(room, 'a');
    await a.play('add', payload: {'n': 4});
    final late = _sync(room, 'c')..start();
    await _settle();
    expect(late.state.total, 4);
    await late.stop();
    await a.play('add', payload: {'n': 1}).catchError((_) => null);
  });

  test('étape locale : les coups attendent puis sont rejoués', () {
    final sync = _sync(_Room(), 'a');
    sync.receive([_add(0, 0, 100), _add(1, 1, 3)]);
    expect(sync.applied, 1);
    sync.resume((s) => _Count(s.turn, 0, s.history));
    expect(sync.applied, 2);
    expect(sync.state.total, 3);
  });
}
