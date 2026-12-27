import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/multiplayer/firebase_anonymous.dart';
import '../../core/multiplayer/firestore_invite_gateway.dart';
import '../../core/multiplayer/firestore_room_gateway.dart';
import '../../core/multiplayer/invite_service.dart';
import '../../core/multiplayer/presence_reader.dart';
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

/// Oublie le flux de l'ancien compte.
void resetLiveInviteFeed() => _liveFeed = null;

/// Flux réel, branché sur Firestore et la connexion anonyme. Une seule instance.
InviteFeed liveInviteFeed() => _liveFeed ??= _buildLiveFeed();

/// Délai max d'attente de l'identifiant anonyme avant d'afficher « aucune
/// invitation » au lieu de tourner indéfiniment (issue #1830).
const Duration kInviteUidTimeout = Duration(seconds: 8);

/// Flux des invitations de [uid] (ou vide sans uid). Chaque abonné reçoit la
/// dernière valeur connue dès l'abonnement, et le flux émet toujours une liste,
/// même si l'authentification tarde ou échoue (#1830, #1798).
Stream<List<FriendInvite>> inviteStreamFor(
  Future<String?> uid,
  InviteGateway gateway,
) {
  List<FriendInvite>? last;
  return Stream.multi((controller) {
    if (last != null) controller.add(last!);
    final sub = _watchOnce(uid, gateway).listen(
      (list) {
        last = list;
        controller.add(list);
      },
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.onCancel = sub.cancel;
    controller.onPause = sub.pause;
    controller.onResume = sub.resume;
  });
}

Stream<List<FriendInvite>> _watchOnce(
  Future<String?> uid,
  InviteGateway gateway,
) async* {
  String? id;
  try {
    id = await uid.timeout(kInviteUidTimeout, onTimeout: () => null);
  } catch (_) {
    id = null;
  }
  if (id == null) {
    yield const <FriendInvite>[];
    return;
  }
  yield* gateway.watch(id);
}

InviteFeed _buildLiveFeed() {
  final db = FirebaseFirestore.instance;
  final gateway = FirestoreInviteGateway(db: db);
  final service = InviteService(
    invites: gateway,
    rooms: RoomService(gateway: FirestoreRoomGateway(db: db)),
    presence: RtdbPresenceReader(db: FirebaseDatabase.instance),
    decliner: FirestoreRoomDecliner(),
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
      JoinOutcome? outcome;
      try {
        outcome = await service.accept(
          uid: id,
          playerId: playerId,
          name: name,
          invite: invite,
        );
      } on NotEnoughCoinsException {
        // Pas assez de pièces : l'invitation reste en attente, la salle n'est pas touchée.
        return null;
      }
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
