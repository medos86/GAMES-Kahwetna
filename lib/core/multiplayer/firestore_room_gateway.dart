import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';

import 'room_service.dart';

/// Région des fonctions Cloud, comme les autres appels (deleteAccount).
const String kFunctionsRegion = 'europe-west1';

/// Code d'erreur renvoyé par le serveur quand le solde ne suffit pas (wallet.js).
const String kNotEnoughCoinsCode = 'failed-precondition';

/// Réservation déjà active pour une autre invitation (#1965).
const String kInvitePendingCode = 'already-exists';

/// Vrai si l'erreur serveur signifie « pas assez de pièces ».
bool isNotEnoughCoinsCode(String code) => code == kNotEnoughCoinsCode;

bool isInvitePendingCode(String code) => code == kInvitePendingCode;

/// Résultat de joinRoomPaid (functions/rooms.js) en valeur de l'application.
JoinOutcome joinOutcomeFromWire(String? wire) {
  return switch (wire) {
    'joined' => JoinOutcome.joined,
    'rejoined' => JoinOutcome.rejoined,
    'full' => JoinOutcome.full,
    _ => JoinOutcome.notFound,
  };
}

/// Traduit l'erreur serveur : solde insuffisant devient une exception dédiée.
Never throwCallableError(FirebaseFunctionsException error) {
  if (isNotEnoughCoinsCode(error.code)) throw const NotEnoughCoinsException();
  if (isInvitePendingCode(error.code)) throw const InvitePendingException();
  throw error;
}

/// Refus par le destinataire via la fonction declineRoomPaid (#1975).
class FirestoreRoomDecliner implements RoomDecliner {
  FirestoreRoomDecliner({FirebaseFunctions? functions})
      : _functions = functions ??
            FirebaseFunctions.instanceFor(region: kFunctionsRegion);

  final FirebaseFunctions _functions;

  @override
  Future<void> decline(String code) async {
    try {
      await _functions
          .httpsCallable('declineRoomPaid')
          .call<Map<dynamic, dynamic>>({'code': code});
    } on FirebaseFunctionsException catch (error) {
      throwCallableError(error);
    }
  }
}

/// Salles dans Firestore (issue #1343). Les règles de firestore/firestore.rules font foi.
///
/// Création et adhésion passent par les fonctions createRoomPaid / joinRoomPaid (#1905) :
/// elles débitent 10 pièces et écrivent la salle dans la même transaction. Le client
/// ne peut plus écrire dans rooms directement.
class FirestoreRoomGateway implements RoomGateway {
  FirestoreRoomGateway({required this.db, FirebaseFunctions? functions})
      : _functions = functions ??
            FirebaseFunctions.instanceFor(region: kFunctionsRegion);

  final FirebaseFirestore db;
  final FirebaseFunctions _functions;

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    try {
      final res = await _functions
          .httpsCallable('createRoomPaid')
          .call<Map<dynamic, dynamic>>({
        'code': code,
        'playerId': playerId,
        'name': name,
      });
      return res.data['outcome'] == 'created';
    } on FirebaseFunctionsException catch (error) {
      throwCallableError(error);
    }
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    try {
      final res = await _functions
          .httpsCallable('joinRoomPaid')
          .call<Map<dynamic, dynamic>>({
        'code': code,
        'playerId': playerId,
        'name': name,
      });
      return joinOutcomeFromWire(res.data['outcome'] as String?);
    } on FirebaseFunctionsException catch (error) {
      throwCallableError(error);
    }
  }

  @override
  Future<void> deleteRoom(String code) async {
    try {
      await _functions
          .httpsCallable('cancelRoomPaid')
          .call<Map<dynamic, dynamic>>({'code': code});
    } on FirebaseFunctionsException catch (error) {
      throwCallableError(error);
    }
  }
}
