import 'package:cloud_firestore/cloud_firestore.dart';

import 'deal_sync.dart';

/// Donne stockée dans rooms/{code}/deal/{uid} (issue #1345).
/// Les règles de firestore/firestore.rules limitent l'écriture à chaque joueur.
class FirestoreDealStore implements DealStore {
  FirestoreDealStore({required this.db, required this.roomCode});

  final FirebaseFirestore db;
  final String roomCode;

  CollectionReference<Map<String, dynamic>> get _deal {
    return db.collection('rooms').doc(roomCode).collection('deal');
  }

  @override
  Future<void> putCommitment(String playerId, String commitment) async {
    final data = <String, dynamic>{'commitment': commitment};
    await _deal.doc(playerId).set(data, SetOptions(merge: true));
  }

  @override
  Future<void> putSeed(String playerId, String seedHex) async {
    final data = <String, dynamic>{'seed': seedHex};
    await _deal.doc(playerId).set(data, SetOptions(merge: true));
  }

  @override
  Future<Map<String, DealRecord>> readAll() async {
    final snap = await _deal.get();
    final records = <String, DealRecord>{};
    for (final doc in snap.docs) {
      final data = doc.data();
      records[doc.id] = DealRecord(
        commitment: data['commitment'] as String?,
        seed: data['seed'] as String?,
      );
    }
    return records;
  }
}
