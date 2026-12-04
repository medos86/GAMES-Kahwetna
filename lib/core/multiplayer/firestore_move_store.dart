import 'package:cloud_firestore/cloud_firestore.dart';

import 'move_sync.dart';

/// Coups stockés dans rooms/{code}/moves/{index} (issue #1346).
/// Le numéro du coup est l'identifiant du document : deux coups ne peuvent pas
/// occuper le même index. Les règles de firestore/firestore.rules limitent l'écriture.
class FirestoreMoveStore implements MoveStore {
  FirestoreMoveStore({required this.db, required this.roomCode});

  final FirebaseFirestore db;
  final String roomCode;

  CollectionReference<Map<String, dynamic>> get _moves {
    return db.collection('rooms').doc(roomCode).collection('moves');
  }

  @override
  Future<void> append(MoveRecord move) async {
    final id = move.index.toString().padLeft(6, '0');
    // create (et non set) : un index déjà pris fait échouer l'écriture.
    await _moves.doc(id).set(move.toJson());
  }

  @override
  Stream<List<MoveRecord>> watchMoves() {
    return _moves.orderBy('index').snapshots().map((snap) {
      return [
        for (final doc in snap.docs) MoveRecord.fromJson(doc.data()),
      ];
    });
  }
}
