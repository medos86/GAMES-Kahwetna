import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'friend_code.dart';
import 'friend_requests.dart';

/// Accès aux demandes et aux amis (issue #1737). Les règles font foi.
abstract interface class FriendGraph {
  /// Propriétaire d'un code actif, ou null si le code est inconnu ou désactivé.
  Future<String?> ownerOfCode(String code);

  /// Vrai si [otherUid] figure dans la liste d'amis de [uid].
  Future<bool> isFriend(String uid, String otherUid);

  /// Nombre d'amis de [uid] (sa propre liste seulement).
  Future<int> friendCount(String uid);

  /// Écrit une demande dans la boîte de [toUid]. Renvoie false si refusée.
  Future<bool> writeRequest(String toUid, String fromUid);

  /// Supprime une demande (acceptée, refusée ou annulée).
  Future<void> deleteRequest(String toUid, String fromUid);

  /// Ajoute [friendUid] dans la liste de [ownerUid].
  Future<void> writeFriendship(String ownerUid, String friendUid);

  /// Retire [friendUid] de la liste de [uid] (sa propre liste seulement).
  Future<void> removeFriendship(String uid, String friendUid);

  /// Bloque [blockedUid] pour [uid].
  Future<void> setBlock(String uid, String blockedUid);

  /// Expéditeurs des demandes reçues par [uid], en direct.
  Stream<List<String>> incomingFrom(String uid);

  /// Identifiants des amis de [uid], en direct.
  Stream<List<String>> friendsOf(String uid);
}

enum SendOutcome {
  sent,
  invalidCode,
  unknownCode,
  self,
  alreadyFriends,
  full,
  refused,
}

/// Demandes d'ami, acceptation et gestion des amis (#1737).
class FriendRequestService {
  FriendRequestService({required this.graph});

  final FriendGraph graph;

  /// Envoie une demande à partir d'un code d'ami.
  Future<SendOutcome> sendByCode({
    required String fromUid,
    required String code,
  }) async {
    if (!isValidFriendCode(code)) return SendOutcome.invalidCode;
    final target = await graph.ownerOfCode(normalizeFriendCode(code));
    if (target == null) return SendOutcome.unknownCode;

    final friends = await graph.isFriend(fromUid, target);
    final count = await graph.friendCount(fromUid);
    final refusal = friendRequestRefusal(
      senderUid: fromUid,
      targetUid: target,
      senderFriendCount: count,
      // Le compte du destinataire n'est pas lisible par le client : la
      // limite côté destinataire est vérifiée par la fonction serveur (#1740).
      targetFriendCount: 0,
      alreadyFriends: friends,
      // Un blocage est volontairement tu : le refus reste générique.
      targetBlockedSender: false,
    );
    switch (refusal) {
      case FriendRequestRefusal.self:
        return SendOutcome.self;
      case FriendRequestRefusal.alreadyFriends:
        return SendOutcome.alreadyFriends;
      case FriendRequestRefusal.senderFull:
        return SendOutcome.full;
      case FriendRequestRefusal.blockedByTarget:
      case FriendRequestRefusal.targetFull:
      case null:
        break;
    }
    final written = await graph.writeRequest(target, fromUid);
    return written ? SendOutcome.sent : SendOutcome.refused;
  }

  /// Accepte une demande : les deux listes d'amis, puis suppression de la demande.
  Future<void> accept({required String uid, required String fromUid}) async {
    await graph.writeFriendship(uid, fromUid);
    await graph.writeFriendship(fromUid, uid);
    await graph.deleteRequest(uid, fromUid);
  }

  /// Refuse une demande reçue.
  Future<void> decline({required String uid, required String fromUid}) {
    return graph.deleteRequest(uid, fromUid);
  }

  /// Annule une demande envoyée.
  Future<void> cancel({required String fromUid, required String toUid}) {
    return graph.deleteRequest(toUid, fromUid);
  }

  /// Retire un ami de sa propre liste.
  Future<void> removeFriend({required String uid, required String friendUid}) {
    return graph.removeFriendship(uid, friendUid);
  }

  /// Bloque un joueur : il ne peut plus envoyer de demande ni d'invitation.
  Future<void> block({required String uid, required String otherUid}) {
    return graph.setBlock(uid, otherUid);
  }
}

/// Dépôt Firestore des demandes et des amis.
class FirestoreFriendGraph implements FriendGraph {
  FirestoreFriendGraph({required this.db});

  final FirebaseFirestore db;

  @override
  Future<String?> ownerOfCode(String code) async {
    final snap = await db.collection('friendCodes').doc(code).get();
    final data = snap.data();
    if (data == null || data['active'] != true) return null;
    return data['ownerUid'] as String?;
  }

  @override
  Future<bool> isFriend(String uid, String otherUid) async {
    final snap = await _friends(uid).doc(otherUid).get();
    return snap.exists;
  }

  @override
  Future<int> friendCount(String uid) async {
    final snap = await _friends(uid).get();
    return snap.size;
  }

  @override
  Future<bool> writeRequest(String toUid, String fromUid) async {
    try {
      await db
          .collection('friendRequests')
          .doc(toUid)
          .collection('incoming')
          .doc(fromUid)
          .set({
        'fromUid': fromUid,
        'toUid': toUid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return true;
    } on FirebaseException {
      return false;
    }
  }

  @override
  Future<void> deleteRequest(String toUid, String fromUid) {
    return db
        .collection('friendRequests')
        .doc(toUid)
        .collection('incoming')
        .doc(fromUid)
        .delete();
  }

  @override
  Future<void> writeFriendship(String ownerUid, String friendUid) {
    return _friends(ownerUid).doc(friendUid).set({
      'since': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> removeFriendship(String uid, String friendUid) {
    return _friends(uid).doc(friendUid).delete();
  }

  @override
  Future<void> setBlock(String uid, String blockedUid) {
    return db
        .collection('blocks')
        .doc(uid)
        .collection('list')
        .doc(blockedUid)
        .set({'since': FieldValue.serverTimestamp()});
  }

  @override
  Stream<List<String>> friendsOf(String uid) {
    // Rejouable : l'écran amis peut se réabonner (#2110), sans bloquer sur un spinner.
    return replayLast(
      _friends(uid)
          .snapshots()
          .map((snap) => snap.docs.map((d) => d.id).toList()),
    );
  }

  @override
  Stream<List<String>> incomingFrom(String uid) {
    return db
        .collection('friendRequests')
        .doc(uid)
        .collection('incoming')
        .snapshots()
        .map((snap) => snap.docs.map((d) => d.id).toList());
  }

  CollectionReference<Map<String, dynamic>> _friends(String uid) {
    return db.collection('friends').doc(uid).collection('list');
  }
}

/// Flux rejouable : chaque nouvel abonné reçoit d'abord la dernière valeur (#2110).
/// Un flux Firestore n'accepte qu'un abonnement : le second échouait et l'écran restait en attente.
Stream<T> replayLast<T>(Stream<T> source) {
  final controller = StreamController<T>.broadcast();
  var hasLast = false;
  T? last;
  source.listen(
    (value) {
      hasLast = true;
      last = value;
      controller.add(value);
    },
    onError: controller.addError,
  );
  return Stream<T>.multi((out) {
    if (hasLast) out.add(last as T);
    final sub = controller.stream.listen(
      out.add,
      onError: out.addError,
      onDone: out.close,
    );
    out.onCancel = () => sub.cancel();
  });
}
