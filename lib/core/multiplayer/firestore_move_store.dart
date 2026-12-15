import 'package:cloud_firestore/cloud_firestore.dart';

import 'move_sync.dart';
import 'reveal_sync.dart';

/// Identifiant de document d'un coup : son numéro sur 6 chiffres (ordre lexicographique = ordre de jeu).
String moveDocId(int index) => index.toString().padLeft(6, '0');

/// Coups stockés dans rooms/{code}/moves/{index} (issue #1346).
/// Le numéro du coup est l'identifiant du document : deux coups ne peuvent pas
/// occuper le même index. Les règles de firestore/firestore.rules limitent l'écriture.
class FirestoreMoveStore implements MoveStore, RevealStore {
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

  /// Seuls les coups à partir de [index] sont lus (#1691).
  @override
  Stream<List<MoveRecord>> watchMovesFrom(int index) {
    final query = _moves
        .where('index', isGreaterThanOrEqualTo: index)
        .orderBy('index');
    return query.snapshots().map((snap) {
      return [
        for (final doc in snap.docs) MoveRecord.fromJson(doc.data()),
      ];
    });
  }

  DocumentReference<Map<String, dynamic>> get _reveal {
    return db
        .collection('rooms')
        .doc(roomCode)
        .collection('reveal')
        .doc('current');
  }

  @override
  Future<void> publish(RevealRecord? reveal) async {
    if (reveal == null) {
      await _reveal.delete();
      return;
    }
    await _reveal.set(reveal.toJson());
  }

  @override
  Stream<RevealRecord?> watchReveal() {
    return _reveal.snapshots().map((snap) {
      final data = snap.data();
      return data == null ? null : RevealRecord.fromJson(data);
    });
  }
}
