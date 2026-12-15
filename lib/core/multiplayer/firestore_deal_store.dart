import 'package:cloud_firestore/cloud_firestore.dart';

import 'deal_sync.dart';

/// Lit une donne stockée : champs absents ou nuls donnent null (pas encore engagée / révélée).
DealRecord dealRecordFrom(Map<String, dynamic> data) {
  return DealRecord(
    commitment: data['commitment'] as String?,
    seed: data['seed'] as String?,
  );
}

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
  Stream<void> get changes => _deal.snapshots().map((_) {});

  @override
  Future<Map<String, DealRecord>> readAll() async {
    final snap = await _deal.get();
    final records = <String, DealRecord>{};
    for (final doc in snap.docs) {
      records[doc.id] = dealRecordFrom(doc.data());
    }
    return records;
  }
}
