import 'package:cloud_firestore/cloud_firestore.dart';

import 'move_sync.dart';

/// Identifiant de document d'un coup : son numéro sur 6 chiffres (ordre lexicographique = ordre de jeu).
String moveDocId(int index) => index.toString().padLeft(6, '0');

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
    // Un index déjà pris ne peut pas être réécrit : les règles interdisent update.
    await _moves.doc(moveDocId(move.index)).set(move.toJson());
  }

  /// Vrai quand les données viennent du serveur, faux quand elles viennent du cache (#1561).
  Stream<bool> watchOnline() {
    return db
        .collection('rooms')
        .doc(roomCode)
        .snapshots(includeMetadataChanges: true)
        .map((snap) => !snap.metadata.isFromCache);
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
