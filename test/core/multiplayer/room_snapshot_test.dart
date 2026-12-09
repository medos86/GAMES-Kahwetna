import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';

void main() {
  group('Suivi de salle (#1557)', () {
    test('document absent : pas de salle', () {
      expect(roomSnapshotFromData(null), isNull);
    });

    test('un seul joueur, en attente : pas lancée', () {
      final room = roomSnapshotFromData({
        'players': ['a'],
        'status': 'waiting',
      })!;
      expect(room.players, ['a']);
      expect(room.started, isFalse);
    });

    test('deux joueurs mais statut waiting : pas lancée', () {
      final room = roomSnapshotFromData({
        'players': ['a', 'b'],
        'status': 'waiting',
      })!;
      expect(room.started, isFalse);
    });

    test('deux joueurs et statut playing : lancée', () {
      final room = roomSnapshotFromData({
        'players': ['a', 'b'],
        'status': 'playing',
      })!;
      expect(room.started, isTrue);
    });

    test('statut absent : traité comme en attente', () {
      final room = roomSnapshotFromData({'players': ['a']})!;
      expect(room.status, 'waiting');
      expect(room.started, isFalse);
    });
  });
}
