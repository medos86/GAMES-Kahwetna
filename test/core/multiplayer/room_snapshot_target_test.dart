import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';

void main() {
  test("l'objectif de la salle est relu (#2237)", () {
    expect(roomSnapshotFromData({'target': 100})!.target, 100);
    expect(roomSnapshotFromData({})!.target, isNull);
  });
}
