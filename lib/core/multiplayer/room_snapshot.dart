import 'package:cloud_firestore/cloud_firestore.dart';

import 'room_service.dart';

/// État d'une salle vu par un joueur : qui est présent et dans quel statut (issue #1557).
class RoomSnapshot {
  const RoomSnapshot({
    required this.players,
    required this.status,
    this.names = const [],
    this.forfeitWinnerUid,
    this.declined = false,
    this.gameId = 'chkobba',
    this.target,
    this.capacity = kRoomPlayerCount,
    this.humans = kRoomPlayerCount,
    this.seats = const {},
  });

  final List<String> players;
  final String status;

  /// Pseudos, dans le même ordre que [players] (#1638).
  final List<String> names;

  /// Gagnant par forfait, écrit par la Cloud Function (#1688), ou null.
  final String? forfeitWinnerUid;

  /// Jeu de la salle (#2060). Les salles sans champ sont des Chkobba.
  final String gameId;

  /// Objectif choisi (et payé) à la création de la salle, ou null.
  final int? target;

  /// Vrai quand le destinataire a refusé le défi (#1975). Distinct de la salle supprimée.
  final bool declined;

  /// Nombre total de places, bots compris (#2359).
  final int capacity;

  /// Nombre d'humains attendus avant le lancement.
  final int humans;

  /// Siège de chaque joueur, stable d'une reconnexion à l'autre.
  final Map<String, int> seats;

  /// Vrai quand tous les humains sont là et la salle est passée en `playing`.
  bool get started => players.length >= humans && status == 'playing';

  /// Siège de [uid], ou null s'il n'est pas dans la salle.
  /// Salle ancienne sans sièges : l'ordre d'arrivée.
  int? seatOf(String uid) {
    final index = players.indexOf(uid);
    if (index < 0) return null;
    return seats[uid] ?? index;
  }
}

/// Lit le document d'une salle. Renvoie null si le document n'existe pas.
RoomSnapshot? roomSnapshotFromData(Map<String, dynamic>? data) {
  if (data == null) return null;
  final raw = data['players'] as List<dynamic>? ?? const [];
  final forfeit = data['forfeit'];
  return RoomSnapshot(
    players: raw.cast<String>(),
    status: data['status'] as String? ?? 'waiting',
    names: (data['names'] as List<dynamic>? ?? const []).cast<String>(),
    forfeitWinnerUid: forfeit is Map ? forfeit['winnerUid'] as String? : null,
    declined: data['declined'] == true,
    gameId: data['gameId'] as String? ?? 'chkobba',
    target: (data['target'] as num?)?.toInt(),
    capacity: (data['capacity'] as num?)?.toInt() ?? kRoomPlayerCount,
    humans: (data['humans'] as num?)?.toInt() ?? kRoomPlayerCount,
    seats: {
      for (final entry
          in (data['seats'] as Map<dynamic, dynamic>? ?? const {}).entries)
        entry.key as String: (entry.value as num).toInt(),
    },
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
