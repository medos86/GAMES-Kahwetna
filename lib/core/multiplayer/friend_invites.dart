/// Invitations directes entre amis (issue #1738). Logique pure, sans Firestore.

/// Durée de vie d'une invitation, en secondes (#1980). Une seule valeur : la réservation
/// de pièces (functions/wallet.js, HOLD_DURATION_MS) et le compte à rebours l'utilisent aussi.
/// Test de parité : functions/test/invite_parity.test.js.
const int kInviteTtlSeconds = 60;

/// Durée de vie d'une invitation.
const Duration kInviteTtl = Duration(seconds: kInviteTtlSeconds);

/// Identifiant déterministe : une seule invitation par expéditeur et par jeu
/// pour un destinataire donné. Les règles refusent une seconde écriture.
String inviteId({required String fromUid, required String game}) {
  return '${fromUid}_$game';
}

enum InviteRefusal {
  /// On ne s'invite pas soi-même.
  self,

  /// Les deux joueurs ne sont pas amis.
  notFriends,

  /// Le destinataire a bloqué l'expéditeur.
  blockedByTarget,

  /// Le destinataire n'est pas connecté : rien n'est créé (#1973).
  targetOffline,

  /// Le destinataire est déjà en partie (#2137).
  targetBusy,

  /// Une invitation pour ce jeu est déjà en attente.
  alreadyPending,
}

/// Renvoie la raison du refus, ou `null` si l'invitation peut être envoyée.
InviteRefusal? inviteRefusal({
  required String senderUid,
  required String targetUid,
  required bool areFriends,
  required bool targetBlockedSender,
  required bool pendingForSameGame,
  bool targetOnline = true,
  bool targetBusy = false,
}) {
  if (senderUid == targetUid) return InviteRefusal.self;
  if (!areFriends) return InviteRefusal.notFriends;
  if (targetBlockedSender) return InviteRefusal.blockedByTarget;
  if (!targetOnline) return InviteRefusal.targetOffline;
  if (targetBusy) return InviteRefusal.targetBusy;
  if (pendingForSameGame) return InviteRefusal.alreadyPending;
  return null;
}

/// Vrai si l'invitation a dépassé sa durée de vie à l'instant [now].
bool isInviteExpired({
  required DateTime createdAt,
  required DateTime now,
  Duration ttl = kInviteTtl,
}) {
  return now.difference(createdAt) >= ttl;
}
