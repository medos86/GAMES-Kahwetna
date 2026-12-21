// Annuler une table supprime la salle (#1637).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

class _RecordingGateway implements RoomGateway {
  final List<String> deleted = [];

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name, {
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  }) async =>
      true;

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async =>
      JoinOutcome.notFound;

  @override
  Future<void> deleteRoom(String code) async => deleted.add(code);
}

void main() {
  test('cancelRoom supprime exactement la salle demandée', () async {
    final gateway = _RecordingGateway();
    await RoomService(gateway: gateway).cancelRoom('ABC23');
    expect(gateway.deleted, ['ABC23']);
  });
}
