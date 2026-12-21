import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_code.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

/// Salles en mémoire. [refuseCreates] simule des codes déjà pris.
class _FakeGateway implements RoomGateway {
  @override
  Future<void> deleteRoom(String code) async {}

  _FakeGateway({this.refuseCreates = 0});

  int refuseCreates;
  int joinCalls = 0;
  final Map<String, List<String>> rooms = {};
  final Map<String, List<String>> playerIds = {};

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
    if (refuseCreates > 0) {
      refuseCreates--;
      return false;
    }
    if (rooms.containsKey(code)) return false;
    rooms[code] = [uid];
    playerIds[code] = [playerId];
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    joinCalls++;
    final players = rooms[code];
    final outcome = decideJoin(players, uid);
    if (outcome == JoinOutcome.joined) {
      rooms[code] = [...players!, uid];
      playerIds[code] = [...playerIds[code]!, playerId];
    }
    return outcome;
  }
}

void main() {
  group('Décision pour rejoindre une salle (#1343)', () {
    test('salle inconnue : introuvable', () {
      expect(decideJoin(null, 'bob'), JoinOutcome.notFound);
    });

    test('une place libre : rejoint', () {
      expect(decideJoin(['alice'], 'bob'), JoinOutcome.joined);
    });

    test('salle pleine : refusé', () {
      expect(decideJoin(['alice', 'bob'], 'carol'), JoinOutcome.full);
    });

    test('joueur déjà présent : revient dans sa salle, même pleine', () {
      expect(decideJoin(['alice'], 'alice'), JoinOutcome.rejoined);
      expect(decideJoin(['alice', 'bob'], 'bob'), JoinOutcome.rejoined);
    });
  });

  group('Service de salles (#1343)', () {
    test('créer une salle : renvoie un code utilisable', () async {
      final gateway = _FakeGateway();
      final service = RoomService(gateway: gateway);
      final code = await service.createRoom('alice', 'pid-alice');
      expect(isValidRoomCode(code), isTrue);
      expect(gateway.rooms[code], ['alice']);
    });

    test('code pris : retente jusqu\'à en trouver un libre', () async {
      final gateway = _FakeGateway(refuseCreates: 2);
      final service = RoomService(gateway: gateway, random: Random(7));
      final code = await service.createRoom('alice', 'pid-alice');
      expect(gateway.rooms[code], ['alice']);
    });

    test('aucun code libre après les tentatives : erreur explicite', () async {
      final gateway = _FakeGateway(refuseCreates: 99);
      final service = RoomService(gateway: gateway, maxAttempts: 3);
      expect(
        () => service.createRoom('alice', 'pid-alice'),
        throwsA(isA<RoomCodeUnavailableException>()),
      );
    });

    test('code mal formé : refusé sans toucher à la base', () async {
      final gateway = _FakeGateway();
      final service = RoomService(gateway: gateway);
      final outcome = await service.joinRoom('0I', 'bob', 'pid-bob');
      expect(outcome, JoinOutcome.invalidCode);
      expect(gateway.joinCalls, 0);
    });

    test('code inconnu : introuvable', () async {
      final gateway = _FakeGateway();
      final service = RoomService(gateway: gateway);
      final outcome = await service.joinRoom('ZZZZ', 'bob', 'pid-bob');
      expect(outcome, JoinOutcome.notFound);
    });

    test('rejoindre avec un code tapé en minuscules', () async {
      final gateway = _FakeGateway();
      final service = RoomService(gateway: gateway);
      final code = await service.createRoom('alice', 'pid-alice');
      final lower = code.toLowerCase();
      final outcome = await service.joinRoom(lower, 'bob', 'pid-bob');
      expect(outcome, JoinOutcome.joined);
      expect(gateway.rooms[code], ['alice', 'bob']);
    });

    test('salle pleine : le troisième joueur est refusé', () async {
      final gateway = _FakeGateway();
      final service = RoomService(gateway: gateway);
      final code = await service.createRoom('alice', 'pid-alice');
      await service.joinRoom(code, 'bob', 'pid-bob');
      final outcome = await service.joinRoom(code, 'carol', 'pid-carol');
      expect(outcome, JoinOutcome.full);
    });

    test('identifiant interne suit la salle (#1635)', () async {
      final gateway = _FakeGateway();
      final service = RoomService(gateway: gateway);
      final code = await service.createRoom('alice', 'pid-alice');
      await service.joinRoom(code, 'bob', 'pid-bob');
      expect(gateway.playerIds[code], ['pid-alice', 'pid-bob']);
    });
  });
}
