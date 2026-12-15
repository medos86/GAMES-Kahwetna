import 'package:cloud_firestore/cloud_firestore.dart';

import 'round_ack_sync.dart';

/// Accords de fin de manche stockés dans rooms/{code}/acks/{round}_{uid} (issue #1844).
/// Un accord est écrit une seule fois, par son auteur : les règles interdisent la modification.
class FirestoreRoundAckStore implements RoundAckStore {
  FirestoreRoundAckStore({required this.db, required this.roomCode});

  final FirebaseFirestore db;
  final String roomCode;

  CollectionReference<Map<String, dynamic>> get _acks {
    return db.collection('rooms').doc(roomCode).collection('acks');
  }

  @override
  Future<void> publish(RoundAckRecord ack) async {
    await _acks.doc('${ack.round}_${ack.playerId}').set(ack.toJson());
  }

  @override
  Stream<Set<String>> watchAcks(int round) {
    final query = _acks.where('round', isEqualTo: round);
    return query.snapshots().map((snap) {
      return {
        for (final doc in snap.docs)
          RoundAckRecord.fromJson(doc.data()).playerId,
      };
    });
  }
}
