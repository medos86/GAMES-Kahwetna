/// Demandes d'ami (issue #1737). Logique pure, sans Firestore : testable sans émulateur.

/// Plafond d'amis par joueur, validé le 14/12/2026.
const int kMaxFriends = 20;

enum FriendRequestRefusal {
  /// On ne s'ajoute pas soi-même.
  self,

  /// Les deux joueurs sont déjà amis.
  alreadyFriends,

  /// Le destinataire a bloqué l'expéditeur.
  blockedByTarget,

  /// L'expéditeur a atteint le plafond d'amis.
  senderFull,

  /// Le destinataire a atteint le plafond d'amis.
  targetFull,
}

/// Renvoie la raison du refus, ou `null` si la demande peut être envoyée.
FriendRequestRefusal? friendRequestRefusal({
  required String senderUid,
  required String targetUid,
  required int senderFriendCount,
  required int targetFriendCount,
  required bool alreadyFriends,
  required bool targetBlockedSender,
}) {
  if (senderUid == targetUid) return FriendRequestRefusal.self;
  if (alreadyFriends) return FriendRequestRefusal.alreadyFriends;
  if (targetBlockedSender) return FriendRequestRefusal.blockedByTarget;
  if (senderFriendCount >= kMaxFriends) return FriendRequestRefusal.senderFull;
  if (targetFriendCount >= kMaxFriends) return FriendRequestRefusal.targetFull;
  return null;
}

/// Vrai si l'acceptation d'une demande ferait dépasser le plafond à l'un des deux joueurs.
bool canAcceptFriendRequest({
  required int acceptorFriendCount,
  required int requesterFriendCount,
}) {
  return acceptorFriendCount < kMaxFriends &&
      requesterFriendCount < kMaxFriends;
}
