import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_code.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

/// Salles en mémoire. [refuseCreates] simule des codes déjà pris.
class _FakeGateway implements RoomGateway {
  _FakeGateway({this.refuseCreates = 0});

  int refuseCreates;
  int joinCalls = 0;
  final Map<String, List<String>> rooms = {};

  @override
  Future<bool> createRoom(String code, String uid) async {
    if (refuseCreates > 0) {
      refuseCreates--;
      return false;
    }
    if (rooms.containsKey(code)) return false;
    rooms[code] = [uid];
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(String code, String uid) async {
    joinCalls++;
    final players = rooms[code];
    final outcome = decideJoin(players, uid);
    if (outcome == JoinOutcome.joined) rooms[code] = [...players!, uid];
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
      final code = await RoomService(gateway: gateway).createRoom('alice');
      expect(isValidRoomCode(code), isTrue);
      expect(gateway.rooms[code], ['alice']);
    });

    test('code pris : retente jusqu\'à en trouver un libre', () async {
      final gateway = _FakeGateway(refuseCreates: 2);
      final code = await RoomService(
        gateway: gateway,
        random: Random(7),
      ).createRoom('alice');
      expect(gateway.rooms[code], ['alice']);
    });

    test('aucun code libre après les tentatives : erreur explicite', () async {
      final gateway = _FakeGateway(refuseCreates: 99);
      final service = RoomService(gateway: gateway, maxAttempts: 3);
      expect(
        () => service.createRoom('alice'),
        throwsA(isA<RoomCodeUnavailableException>()),
      );
    });

    test('code mal formé : refusé sans toucher à la base', () async {
      final gateway = _FakeGateway();
      final outcome = await RoomService(gateway: gateway).joinRoom('0I', 'bob');
      expect(outcome, JoinOutcome.invalidCode);
      expect(gateway.joinCalls, 0);
    });

    test('code inconnu : introuvable', () async {
      final gateway = _FakeGateway();
      final outcome =
          await RoomService(gateway: gateway).joinRoom('ZZZZ', 'bob');
      expect(outcome, JoinOutcome.notFound);
    });

    test('rejoindre avec un code tapé en minuscules', () async {
      final gateway = _FakeGateway();
      final service = RoomService(gateway: gateway);
      final code = await service.createRoom('alice');
      final outcome = await service.joinRoom(code.toLowerCase(), 'bob');
      expect(outcome, JoinOutcome.joined);
      expect(gateway.rooms[code], ['alice', 'bob']);
    });

    test('salle pleine : le troisième joueur est refusé', () async {
      final gateway = _FakeGateway();
      final service = RoomService(gateway: gateway);
      final code = await service.createRoom('alice');
      await service.joinRoom(code, 'bob');
      expect(await service.joinRoom(code, 'carol'), JoinOutcome.full);
    });
  });
}
