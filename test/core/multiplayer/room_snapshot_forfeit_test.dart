import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';

void main() {
  group('forfait dans la salle (#1688)', () {
    test('sans forfait, le gagnant est null', () {
      final snap = roomSnapshotFromData({
        'players': ['a', 'b'],
        'status': 'playing',
      });
      expect(snap?.forfeitWinnerUid, isNull);
    });

    test('le gagnant écrit par la fonction est lu', () {
      final snap = roomSnapshotFromData({
        'players': ['a', 'b'],
        'status': 'finished',
        'forfeit': {'winnerUid': 'a', 'loserUid': 'b'},
      });
      expect(snap?.forfeitWinnerUid, 'a');
    });

    test('un champ forfeit mal formé ne plante pas', () {
      final snap = roomSnapshotFromData({
        'players': ['a', 'b'],
        'status': 'playing',
        'forfeit': 'n\'importe quoi',
      });
      expect(snap?.forfeitWinnerUid, isNull);
    });
  });
}
