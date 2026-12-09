import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';

void main() {
  group('Suivi de salle (#1557)', () {
    test('document absent : pas de salle', () {
      expect(roomSnapshotFromData(null), isNull);
    });

    test('un seul joueur : pas lancée', () {
      const room = RoomSnapshot(players: ['a'], status: 'waiting');
      expect(room.started, isFalse);
    });

    test('deux joueurs mais waiting : pas lancée', () {
      const room = RoomSnapshot(players: ['a', 'b'], status: 'waiting');
      expect(room.started, isFalse);
    });

    test('deux joueurs et playing : lancée', () {
      const room = RoomSnapshot(players: ['a', 'b'], status: 'playing');
      expect(room.started, isTrue);
    });

    test('statut absent : en attente', () {
      final room = roomSnapshotFromData({'players': ['a']});
      expect(room?.status, 'waiting');
    });
  });
}
