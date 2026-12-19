import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';

void main() {
  group('refus explicite dans la salle (#1975)', () {
    test('declined true : le snapshot le signale', () {
      final snap = roomSnapshotFromData({
        'players': ['alice'],
        'status': 'waiting',
        'declined': true,
      });
      expect(snap?.declined, isTrue);
    });

    test('pas de champ declined : pas de refus', () {
      final snap = roomSnapshotFromData({
        'players': ['alice'],
        'status': 'waiting',
      });
      expect(snap?.declined, isFalse);
    });

    test('salle absente : aucun snapshot, donc pas de refus', () {
      expect(roomSnapshotFromData(null), isNull);
    });
  });
}
