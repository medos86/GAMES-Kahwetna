// Jeu de la salle : transmis à la création et lu dans le snapshot (#2060).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';

/// Passerelle qui retient le jeu demandé à la création.
class _RecordingGateway implements RoomGateway {
  String? lastGameId;

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name, {
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  }) async {
    lastGameId = gameId;
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async =>
      JoinOutcome.joined;

  @override
  Future<void> deleteRoom(String code) async {}
}

void main() {
  test('le jeu demandé est transmis à la passerelle', () async {
    final gateway = _RecordingGateway();
    final service = RoomService(gateway: gateway, random: Random(1));

    await service.createRoom('alice', 'alice-id', gameId: 'domino');

    expect(gateway.lastGameId, 'domino');
  });

  test('sans jeu demandé, la création utilise Chkobba', () async {
    final gateway = _RecordingGateway();
    final service = RoomService(gateway: gateway, random: Random(1));

    await service.createRoom('alice', 'alice-id');

    expect(gateway.lastGameId, 'chkobba');
  });

  test('un snapshot sans champ gameId est une Chkobba', () {
    final snap = roomSnapshotFromData({
      'players': ['a'],
      'status': 'waiting'
    });
    expect(snap!.gameId, 'chkobba');
  });

  test('un snapshot lit le gameId de la salle', () {
    final snap = roomSnapshotFromData({
      'players': ['a'],
      'status': 'waiting',
      'gameId': 'domino',
    });
    expect(snap!.gameId, 'domino');
  });
}
