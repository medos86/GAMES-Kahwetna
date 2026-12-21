import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/network_guard.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

/// Salles : la création peut être interrompue par une coupure après l'écriture serveur.
class _Rooms implements RoomGateway {
  final List<String> created = [];
  final List<String> deleted = [];
  bool dropDuringCreate = false;
  bool failDelete = false;

  @override
  Future<bool> createRoom(
    String c,
    String u,
    String p,
    String n, {
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  }) async {
    created.add(c);
    if (dropDuringCreate) throw const ConnectionLostException();
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(String c, String u, String p, String n) async =>
      JoinOutcome.joined;

  @override
  Future<void> deleteRoom(String code) async {
    if (failDelete) throw StateError('réseau');
    deleted.add(code);
  }
}

void main() {
  group('création de salle interrompue (#1982)', () {
    test('coupure pendant la création : salle supprimée', () async {
      final gateway = _Rooms()..dropDuringCreate = true;
      await expectLater(
        RoomService(gateway: gateway).createRoom('alice', 'p1'),
        throwsA(isA<ConnectionLostException>()),
      );
      expect(gateway.deleted, gateway.created);
      expect(gateway.deleted, isNotEmpty);
    });

    test('coupure et suppression impossible : on remonte la coupure', () async {
      final gateway = _Rooms()
        ..dropDuringCreate = true
        ..failDelete = true;
      await expectLater(
        RoomService(gateway: gateway).createRoom('alice', 'p1'),
        throwsA(isA<ConnectionLostException>()),
      );
      expect(gateway.deleted, isEmpty);
    });

    test('création normale : aucune suppression', () async {
      final gateway = _Rooms();
      final code =
          await RoomService(gateway: gateway).createRoom('alice', 'p1');
      expect(code, isNotEmpty);
      expect(gateway.deleted, isEmpty);
    });
  });
}
