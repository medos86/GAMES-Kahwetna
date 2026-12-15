import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/multiplayer/firebase_anonymous.dart';
import '../../core/multiplayer/firestore_invite_gateway.dart';
import '../../core/multiplayer/firestore_room_gateway.dart';
import '../../core/multiplayer/invite_service.dart';
import '../../core/multiplayer/room_service.dart';
import '../../core/services/profile_store.dart';

/// Flux des invitations reçues pour le menu (#1741). Créé une seule fois, pour
/// ne pas réabonner Firestore à chaque reconstruction du menu.
class InviteFeed {
  const InviteFeed({
    required this.stream,
    required this.onDecline,
    required this.onAccept,
  });

  final Stream<List<FriendInvite>> stream;
  final Future<void> Function(FriendInvite invite) onDecline;

  /// Rejoint la salle de l'invitation. Renvoie le code de la salle si le
  /// joueur est entré, sinon null (invitation expirée, pleine ou introuvable).
  final Future<String?> Function(FriendInvite invite, String name) onAccept;
}

InviteFeed? _liveFeed;

/// Flux réel, branché sur Firestore et la connexion anonyme. Une seule instance.
InviteFeed liveInviteFeed() => _liveFeed ??= _buildLiveFeed();

/// Flux des invitations de [uid] (ou vide sans uid). Diffusé (broadcast) : l'onglet
/// Invitations peut se réabonner sans lever « Stream has already been listened to » (#1798).
Stream<List<FriendInvite>> inviteStreamFor(
  Future<String?> uid,
  InviteGateway gateway,
) {
  return Stream.fromFuture(uid)
      .asyncExpand((id) {
        if (id == null) return const Stream<List<FriendInvite>>.empty();
        return gateway.watch(id);
      })
      .asBroadcastStream();
}

InviteFeed _buildLiveFeed() {
  final db = FirebaseFirestore.instance;
  final gateway = FirestoreInviteGateway(db: db);
  final service = InviteService(
    invites: gateway,
    rooms: RoomService(gateway: FirestoreRoomGateway(db: db)),
  );
  final uid = firebaseAnonymousSignIn();
  final stream = inviteStreamFor(uid, gateway);
  return InviteFeed(
    stream: stream,
    onDecline: (invite) async {
      final id = await uid;
      if (id == null) return;
      await service.decline(uid: id, invite: invite);
    },
    onAccept: (invite, name) async {
      final id = await uid;
      if (id == null) return null;
      final playerId = await ensureOnlineId();
      final outcome = await service.accept(
        uid: id,
        playerId: playerId,
        name: name,
        invite: invite,
      );
      if (outcome == JoinOutcome.joined || outcome == JoinOutcome.rejoined) {
        return invite.roomId;
      }
      // Salle pleine ou introuvable : l'invitation n'a plus d'objet.
      if (outcome != null) {
        await service.dismiss(uid: id, invite: invite);
      }
      return null;
    },
  );
}
