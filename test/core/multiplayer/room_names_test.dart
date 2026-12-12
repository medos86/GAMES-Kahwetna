// Pseudos des joueurs lus depuis la salle, pour les récents (#1638).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';

void main() {
  test('les pseudos sont lus dans le même ordre que les joueurs', () {
    final room = roomSnapshotFromData({
      'players': ['uid-a', 'uid-b'],
      'names': ['Ana', 'Bilel'],
      'status': 'playing',
    });
    expect(room!.names, ['Ana', 'Bilel']);
    expect(room.players, ['uid-a', 'uid-b']);
  });

  test('une salle sans pseudos (anciennes salles) donne une liste vide', () {
    final room = roomSnapshotFromData({
      'players': ['uid-a'],
      'status': 'waiting',
    });
    expect(room!.names, isEmpty);
  });
}
