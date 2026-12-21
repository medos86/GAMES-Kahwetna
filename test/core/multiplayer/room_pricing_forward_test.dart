// Objectif et payeur transmis à la passerelle de création (tarifs 11/21, 50/100).
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

/// Passerelle qui retient l'objectif et le payeur demandés à la création.
class _RecordingGateway implements RoomGateway {
  int? lastTarget;
  bool? lastPayAll;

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
    lastTarget = target;
    lastPayAll = payAll;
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
  test('l objectif et le payeur choisis sont transmis à la passerelle', () async {
    final gateway = _RecordingGateway();
    final service = RoomService(gateway: gateway, random: Random(1));

    await service.createRoom(
      'alice',
      'alice-id',
      gameId: 'chkobba',
      target: 21,
      payAll: true,
    );

    expect(gateway.lastTarget, 21);
    expect(gateway.lastPayAll, isTrue);
  });

  test('sans objectif, la passerelle reçoit null et le partage habituel', () async {
    final gateway = _RecordingGateway();
    final service = RoomService(gateway: gateway, random: Random(1));

    await service.createRoom('alice', 'alice-id');

    expect(gateway.lastTarget, isNull);
    expect(gateway.lastPayAll, isFalse);
  });
}
