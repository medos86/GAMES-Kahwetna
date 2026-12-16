import 'package:cloud_firestore/cloud_firestore.dart';

import 'room_data.dart';
import 'room_service.dart';

/// Salles dans Firestore (issue #1343). Les règles de firestore/firestore.rules font foi.
///
/// Création et adhésion passent par une transaction : deux joueurs ne peuvent pas
/// prendre la dernière place ni le même code en même temps.
class FirestoreRoomGateway implements RoomGateway {
  FirestoreRoomGateway({required this.db});

  final FirebaseFirestore db;

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) {
    return db.runTransaction<bool>((tx) async {
      final ref = db.collection('rooms').doc(code);
      final snap = await tx.get(ref);
      if (snap.exists) return false;
      tx.set(
        ref,
        newRoomData(
          uid: uid,
          playerId: playerId,
          name: name,
          createdAt: FieldValue.serverTimestamp(),
        ),
      );
      return true;
    });
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    try {
      return await db.runTransaction<JoinOutcome>((tx) async {
        final ref = db.collection('rooms').doc(code);
        final snap = await tx.get(ref);
        final raw = snap.data()?['players'] as List<dynamic>?;
        final players = raw?.cast<String>();
        final outcome = decideJoin(snap.exists ? players : null, uid);
        if (outcome == JoinOutcome.joined) {
          final rawIds = snap.data()?['playerIds'] as List<dynamic>?;
          final ids = rawIds?.cast<String>() ?? const <String>[];
          final rawNames = snap.data()?['names'] as List<dynamic>?;
          final names = rawNames?.cast<String>() ?? const <String>[];
          tx.update(ref, {
            'players': [...players!, uid],
            'playerIds': [...ids, playerId],
            'names': [...names, name],
            'status': 'playing'
          });
        }
        return outcome;
      });
    } on FirebaseException catch (error) {
      // Les règles refusent à un non-membre la lecture d'une salle pleine :
      // c'est donc une salle pleine, pas une erreur.
      if (error.code == 'permission-denied') return JoinOutcome.full;
      rethrow;
    }
  }

  @override
  Future<void> deleteRoom(String code) {
    return db.collection('rooms').doc(code).delete();
  }
}
