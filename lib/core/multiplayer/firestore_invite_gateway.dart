import 'package:cloud_firestore/cloud_firestore.dart';

import 'invite_service.dart';
import 'network_guard.dart';

/// Invitations dans Firestore (issue #1738). Les règles font foi.
class FirestoreInviteGateway implements InviteGateway {
  FirestoreInviteGateway({required this.db});

  final FirebaseFirestore db;

  CollectionReference<Map<String, dynamic>> _invitesOf(String uid) {
    return db.collection('users').doc(uid).collection('invites');
  }

  @override
  Future<InviteWrite> write(String targetUid, FriendInvite invite) async {
    try {
      // set crée le document si les règles de création l'acceptent (ami, non
      // bloqué). Si une invitation existe déjà pour ce jeu, c'est une mise à
      // jour, que les règles refusent : une seule invitation à la fois.
      // Le Future de set ne se résout qu'à la confirmation serveur : on le borne (#1983).
      await withNetworkTimeout(
        _invitesOf(targetUid).doc(invite.id).set({
          'fromUid': invite.fromUid,
          'game': invite.game,
          'roomId': invite.roomId,
          'createdAt': FieldValue.serverTimestamp(),
          'expiresAt': Timestamp.fromDate(invite.expiresAt),
        }),
      );
      return InviteWrite.written;
    } on FirebaseException {
      return InviteWrite.refused;
    }
  }

  @override
  Future<void> delete(String uid, String inviteId) {
    return _invitesOf(uid).doc(inviteId).delete();
  }

  @override
  Future<bool> isFriend(String uid, String otherUid) async {
    final snap = await db
        .collection('friends')
        .doc(uid)
        .collection('list')
        .doc(otherUid)
        .get();
    return snap.exists;
  }

  @override
  Stream<List<FriendInvite>> watch(String uid) {
    return _invitesOf(uid).snapshots().map((snap) {
      return snap.docs.map((doc) {
        final data = doc.data();
        return FriendInvite(
          id: doc.id,
          fromUid: data['fromUid'] as String,
          game: data['game'] as String,
          roomId: data['roomId'] as String,
          expiresAt: (data['expiresAt'] as Timestamp).toDate(),
        );
      }).toList();
    });
  }
}
