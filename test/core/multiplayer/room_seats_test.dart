// Salles de 2 à 4 joueurs (#2359).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/online_game.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';

void main() {
  const ids = ['a', 'b', 'c', 'd'];

  test('decideJoin à 2, 3 et 4 places', () {
    for (final count in [2, 3, 4]) {
      expect(
        decideJoin(ids.sublist(0, count - 1), 'z', playerCount: count),
        JoinOutcome.joined,
      );
      expect(
        decideJoin(ids.sublist(0, count), 'z', playerCount: count),
        JoinOutcome.full,
      );
      expect(
        decideJoin(ids.sublist(0, count), 'a', playerCount: count),
        JoinOutcome.rejoined,
      );
    }
  });

  test('started attend tous les humains, à 2, 3 et 4', () {
    for (final count in [2, 3, 4]) {
      RoomSnapshot room(int present, String status) => RoomSnapshot(
            players: ids.sublist(0, present),
            status: status,
            capacity: 4,
            humans: count,
          );
      expect(room(count - 1, 'playing').started, isFalse);
      expect(room(count, 'waiting').started, isFalse);
      expect(room(count, 'playing').started, isTrue);
    }
  });

  test('salle ancienne : 2 places et sièges par ordre d arrivée', () {
    final room = roomSnapshotFromData({
      'players': ['a', 'b'],
      'status': 'playing',
    })!;
    expect(room.capacity, 2);
    expect(room.humans, 2);
    expect(room.started, isTrue);
    expect(room.seatOf('b'), 1);
    expect(room.seatOf('z'), isNull);
  });

  test('salle à 4 : places, humains et sièges lus du document', () {
    final room = roomSnapshotFromData({
      'players': ['a', 'b'],
      'status': 'waiting',
      'capacity': 4,
      'humans': 2,
      'seats': {'a': 0, 'b': 2},
    })!;
    expect(room.capacity, 4);
    expect(room.humans, 2);
    expect(room.seatOf('b'), 2);
  });

  test('places par jeu : la taille par défaut est la plus petite', () {
    for (final game in onlineGames) {
      expect(game.playerCount, game.seatCounts.first);
    }
    expect(kGameSeatCounts['coinche'], [4]);
    expect(kGameSeatCounts['rami'], [2, 3, 4]);
    const unknown = OnlineGame(
      id: 'x',
      name: 'X',
      frenchLabel: 'x',
      arabicLabel: 'x',
      playerCount: 3,
    );
    expect(unknown.seatCounts, [3]);
  });
}
