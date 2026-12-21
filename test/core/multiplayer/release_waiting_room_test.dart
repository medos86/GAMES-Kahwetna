import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

/// Salles en mémoire : [failing] simule une panne réseau à l'annulation.
class _Rooms implements RoomGateway {
  final List<String> cancelled = [];
  bool failing = false;

  @override
  Future<bool> createRoom(
    String c,
    String u,
    String p,
    String n, {
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  }) async =>
      true;

  @override
  Future<JoinOutcome> joinRoom(String c, String u, String p, String n) async =>
      JoinOutcome.joined;

  @override
  Future<void> deleteRoom(String code) async {
    if (failing) throw StateError('réseau');
    cancelled.add(code);
  }
}

void main() {
  group('libération de la salle à la fermeture de l\'attente (#1979)', () {
    test('écran fermé pendant l\'attente : la salle est annulée', () async {
      final gateway = _Rooms();
      await releaseWaitingRoom('ABC234', RoomService(gateway: gateway));
      expect(gateway.cancelled, ['ABC234']);
    });

    test('aucune attente en cours : rien à libérer', () async {
      final gateway = _Rooms();
      await releaseWaitingRoom(null, RoomService(gateway: gateway));
      expect(gateway.cancelled, isEmpty);
    });

    test('sans service de salles : rien, sans exception', () async {
      await releaseWaitingRoom('ABC234', null);
    });

    test('échec réseau : ignoré sans exception', () async {
      final gateway = _Rooms()..failing = true;
      await releaseWaitingRoom('ABC234', RoomService(gateway: gateway));
      expect(gateway.cancelled, isEmpty);
    });
  });
}
