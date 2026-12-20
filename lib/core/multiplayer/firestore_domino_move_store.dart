import 'package:cloud_firestore/cloud_firestore.dart';

import 'domino_move_sync.dart';
import 'firestore_move_store.dart' show moveDocId;

/// Coups de Domino stockés dans rooms/{code}/domino_moves/{index} (#2079).
/// Même principe que les coups de la Chkobba : le numéro du coup est l'identifiant
/// du document, donc un index ne peut pas être écrit deux fois.
class FirestoreDominoMoveStore implements DominoMoveStore {
  FirestoreDominoMoveStore({required this.db, required this.roomCode});

  final FirebaseFirestore db;
  final String roomCode;

  CollectionReference<Map<String, dynamic>> get _moves {
    return db.collection('rooms').doc(roomCode).collection('domino_moves');
  }

  @override
  Future<void> append(DominoMoveRecord move) async {
    await _moves.doc(moveDocId(move.index)).set(move.toJson());
  }

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) {
    final query = _moves.where('index', isGreaterThanOrEqualTo: index);
    return query.orderBy('index').snapshots().map((snap) {
      return [
        for (final doc in snap.docs) DominoMoveRecord.fromJson(doc.data()),
      ];
    });
  }
}
