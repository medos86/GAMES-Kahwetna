import 'package:cloud_firestore/cloud_firestore.dart';

import 'room_service.dart';

/// État d'une salle vu par un joueur : qui est présent et dans quel statut (issue #1557).
class RoomSnapshot {
  const RoomSnapshot({
    required this.players,
    required this.status,
    this.names = const [],
  });

  final List<String> players;
  final String status;

  /// Pseudos, dans le même ordre que [players] (#1638).
  final List<String> names;

  /// Vrai quand les deux places sont prises et la salle est passée en `playing`.
  bool get started => players.length >= kRoomPlayerCount && status == 'playing';
}

/// Lit le document d'une salle. Renvoie null si le document n'existe pas.
RoomSnapshot? roomSnapshotFromData(Map<String, dynamic>? data) {
  if (data == null) return null;
  final raw = data['players'] as List<dynamic>? ?? const [];
  return RoomSnapshot(
    players: raw.cast<String>(),
    status: data['status'] as String? ?? 'waiting',
    names: (data['names'] as List<dynamic>? ?? const []).cast<String>(),
  );
}

/// Suit la salle en temps réel dans Firestore.
Stream<RoomSnapshot?> watchRoomInFirestore(FirebaseFirestore db, String code) {
  return db
      .collection('rooms')
      .doc(code)
      .snapshots()
      .map((snap) => roomSnapshotFromData(snap.data()));
}
