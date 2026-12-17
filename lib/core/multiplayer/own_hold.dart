// Réservation de pièces du joueur (hold, issues #1915, #1917, #1918).
//
// Pendant l'attente d'une invitation, wallets/{uid}.hold réserve 10 pièces pour une salle.
// Le joueur peut la lever lui-même (règle étroite de firestore.rules, #1918) : annulation,
// refus, expiration, ou nettoyage au lancement si l'app a été fermée pendant l'attente.

import 'package:cloud_firestore/cloud_firestore.dart';

/// Vrai si le solde [wallet] réserve la salle [roomCode] : cette réservation doit être levée.
bool holdBelongsToRoom(Map<String, dynamic>? wallet, String roomCode) {
  final hold = wallet?['hold'];
  return hold is Map && hold['roomId'] == roomCode;
}

/// Vrai si une réservation non expirée existe à [now] (invitation encore en attente).
bool holdIsActive(Map<String, dynamic>? wallet, DateTime now) {
  final hold = wallet?['hold'];
  if (hold is! Map) return false;
  final until = hold['until'];
  return until is Timestamp && until.toDate().isAfter(now);
}

/// Lève la réservation de [roomCode], sans toucher au solde. Ne fait rien si la
/// réservation d'une autre salle est en cours.
Future<void> releaseOwnHold(FirebaseFirestore db, String uid, String roomCode) {
  final ref = db.collection('wallets').doc(uid);
  return db.runTransaction((tx) async {
    final snap = await tx.get(ref);
    if (!snap.exists || !holdBelongsToRoom(snap.data(), roomCode)) return;
    tx.update(ref, {'hold': FieldValue.delete()});
  });
}

/// Au lancement : si une réservation reste sur une salle qui attend encore ce joueur seul,
/// supprime cette salle puis lève la réservation (app fermée pendant l'attente, #1917).
Future<void> releaseLeftoverHold(FirebaseFirestore db, String uid) async {
  final wallet = await db.collection('wallets').doc(uid).get();
  final data = wallet.data();
  final hold = data?['hold'];
  if (hold is! Map || hold['roomId'] is! String) return;
  final code = hold['roomId'] as String;
  final roomRef = db.collection('rooms').doc(code);
  final room = await roomRef.get();
  final roomData = room.data();
  if (room.exists &&
      roomData?['status'] == 'waiting' &&
      roomData?['players'] is List &&
      (roomData!['players'] as List).length == 1 &&
      (roomData['players'] as List).first == uid) {
    await roomRef.delete();
  }
  await releaseOwnHold(db, uid, code);
}
