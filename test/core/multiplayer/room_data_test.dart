import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_data.dart';

void main() {
  test('une salle neuve est en attente, horodatée et sans second joueur', () {
    final data = newRoomData(
      uid: 'me',
      playerId: 'pid',
      name: 'Moi',
      createdAt: 'TS',
    );

    expect(data['players'], ['me']);
    expect(data['playerIds'], ['pid']);
    expect(data['names'], ['Moi']);
    expect(data['status'], 'waiting');
    expect(data['createdAt'], 'TS');
  });
}
