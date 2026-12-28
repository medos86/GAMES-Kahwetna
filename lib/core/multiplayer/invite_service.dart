import 'friend_invites.dart';
import 'network_guard.dart';
import 'presence_reader.dart';
import 'room_service.dart';

/// Invitation reçue, telle que stockée dans users/{uid}/invites (#1738).
class FriendInvite {
  const FriendInvite({
    required this.id,
    required this.fromUid,
    required this.game,
    required this.roomId,
    required this.expiresAt,
  });

  final String id;
  final String fromUid;
  final String game;
  final String roomId;
  final DateTime expiresAt;
}

/// Libère la salle d'un défi resté en attente quand son écran disparaît (#1979).
/// Sans salle ou sans service, ne fait rien. Un échec est ignoré : le nettoyage
/// serveur lève la réservation de toute façon.
Future<void> releaseWaitingRoom(String? code, RoomService? rooms) async {
  if (code == null || rooms == null) return;
  try {
    await rooms.cancelRoom(code);
  } catch (_) {
    return;
  }
}

/// Résultat d'une écriture d'invitation côté base. Firestore renvoie la même
/// erreur (permission refusée) pour un blocage et pour une invitation déjà en
/// attente : le client ne peut pas les distinguer, donc un seul échec.
enum InviteWrite { written, refused }

/// Accès aux invitations. L'implémentation réelle est dans
/// firestore_invite_gateway.dart ; les règles de firestore/firestore.rules font foi.
abstract interface class InviteGateway {
  /// Écrit l'invitation dans la boîte du destinataire.
  Future<InviteWrite> write(String targetUid, FriendInvite invite);

  /// Supprime une invitation (acceptée, refusée ou annulée).
  Future<void> delete(String uid, String inviteId);

  /// Vrai si [uid] figure dans la liste d'amis de [otherUid].
  Future<bool> isFriend(String uid, String otherUid);

  /// Invitations reçues par [uid], mises à jour en direct.
  Stream<List<FriendInvite>> watch(String uid);
}

/// Orchestration des invitations directes (#1738). Aucune interface ici :
/// tout passe par [InviteGateway] et [RoomService], donc testable en mémoire.
class InviteService {
  InviteService({
    required this.invites,
    required this.rooms,
    required this.presence,
    required this.decliner,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  final InviteGateway invites;
  final RoomService rooms;
  final PresenceReader presence;
  final RoomDecliner decliner;
  final DateTime Function() clock;

  /// Envois et acceptations en cours : un second appel identique ne fait rien (#1981).
  final Set<String> _sending = {};
  final Set<String> _accepting = {};

  /// Envoie une invitation à un ami. Crée la salle d'abord, puis l'invitation.
  /// Renvoie null si l'envoi a réussi, sinon la raison du refus.
  Future<InviteRefusal?> send({
    required String fromUid,
    required String playerId,
    required String name,
    required String targetUid,
    required String game,
    void Function(String roomId)? onSent,
    int? target,
    bool payAll = false,
  }) async {
    // Double tap : un seul envoi à la fois pour ce couple (#1981).
    final key = '${fromUid}_${targetUid}_$game';
    if (!_sending.add(key)) return InviteRefusal.alreadyPending;
    try {
      final friends = await invites.isFriend(fromUid, targetUid);
      // Ami hors ligne : on s'arrête avant toute écriture, donc aucune réservation (#1973).
      final online = friends && await presence.isOnline(targetUid);
      final busy = online && await presence.isBusy(targetUid);
      final refusal = inviteRefusal(
        senderUid: fromUid,
        targetUid: targetUid,
        areFriends: friends,
        targetBlockedSender: false,
        pendingForSameGame: false,
        targetOnline: online,
        targetBusy: busy,
      );
      if (refusal != null) return refusal;

      // Le jeu de l'invitation est aussi celui de la salle : sans lui, une
      // invitation Domino créait une salle Chkobba (#2133).
      final roomId = await rooms.createRoom(
        fromUid,
        playerId,
        name: name,
        gameId: game,
        target: target,
        payAll: payAll,
      );
      final invite = FriendInvite(
        id: inviteId(fromUid: fromUid, game: game),
        fromUid: fromUid,
        game: game,
        roomId: roomId,
        expiresAt: clock().add(kInviteTtl),
      );
      final InviteWrite result;
      try {
        result = await invites.write(targetUid, invite);
      } on ConnectionLostException {
        // Pas de confirmation serveur : rien n'est affiché comme envoyé (#1983).
        await _releaseUnconfirmed(roomId, targetUid, invite.id);
        rethrow;
      }
      if (result == InviteWrite.written) {
        onSent?.call(roomId);
        return null;
      }

      // Pas d'invitation : la salle créée pour rien est supprimée. Le motif
      // (blocage ou invitation déjà en attente) n'est pas révélé à l'expéditeur.
      await rooms.cancelRoom(roomId);
      return InviteRefusal.blockedByTarget;
    } finally {
      _sending.remove(key);
    }
  }

  /// Nettoie après une écriture non confirmée : la salle libère la réservation, et
  /// l'invitation est retirée si elle est quand même arrivée. Les échecs sont ignorés.
  Future<void> _releaseUnconfirmed(
    String roomId,
    String targetUid,
    String inviteId,
  ) async {
    try {
      await rooms.cancelRoom(roomId);
    } catch (_) {
      return;
    }
    try {
      await invites.delete(targetUid, inviteId);
    } catch (_) {
      return;
    }
  }

  /// Accepte une invitation reçue et rejoint la salle.
  /// Renvoie null si l'invitation a expiré (elle est alors supprimée).
  Future<JoinOutcome?> accept({
    required String uid,
    required String playerId,
    required String name,
    required FriendInvite invite,
  }) async {
    // Double tap sur « Accepter » : la seconde demande est ignorée (#1981).
    if (!_accepting.add(invite.id)) return null;
    try {
      if (clock().isAfter(invite.expiresAt)) {
        await invites.delete(uid, invite.id);
        return null;
      }
      final outcome = await rooms.joinRoom(
        invite.roomId,
        uid,
        playerId,
        name: name,
      );
      if (outcome == JoinOutcome.joined || outcome == JoinOutcome.rejoined) {
        await invites.delete(uid, invite.id);
      }
      return outcome;
    } finally {
      _accepting.remove(invite.id);
    }
  }

  /// Refuse une invitation : elle disparaît et la salle est libérée.
  Future<void> decline({
    required String uid,
    required FriendInvite invite,
  }) async {
    // Le refus d'abord : le serveur reconnaît le destinataire grâce à son invitation (#1975).
    await decliner.decline(invite.roomId);
    await invites.delete(uid, invite.id);
  }

  /// Retire l'invitation sans toucher à la salle (salle pleine ou introuvable).
  Future<void> dismiss({
    required String uid,
    required FriendInvite invite,
  }) {
    return invites.delete(uid, invite.id);
  }

  /// L'expéditeur annule un défi qu'il a envoyé (#1977). L'invitation et la salle
  /// disparaissent et la réservation est levée.
  Future<void> cancelSent({
    required String fromUid,
    required String targetUid,
    required String game,
    required String roomId,
  }) {
    return cancel(
      targetUid: targetUid,
      invite: FriendInvite(
        id: inviteId(fromUid: fromUid, game: game),
        fromUid: fromUid,
        game: game,
        roomId: roomId,
        expiresAt: clock(),
      ),
    );
  }

  /// L'expéditeur annule sa propre invitation, avant qu'elle ne soit acceptée (#1978).
  /// La salle d'abord : c'est la fonction serveur qui lève la réservation de pièces.
  /// Si elle échoue, l'invitation reste (le destinataire ne peut plus rejoindre une
  /// salle dont l'annulation n'est pas confirmée) et l'erreur remonte à l'appelant.
  /// Un seul nouvel essai : l'annulation côté serveur est idempotente.
  Future<void> cancel({
    required String targetUid,
    required FriendInvite invite,
  }) async {
    try {
      await rooms.cancelRoom(invite.roomId);
    } catch (_) {
      await rooms.cancelRoom(invite.roomId);
    }
    await invites.delete(targetUid, invite.id);
  }
}
