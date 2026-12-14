import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/multiplayer/firebase_anonymous.dart';
import '../../core/multiplayer/firestore_invite_gateway.dart';
import '../../core/multiplayer/firestore_room_gateway.dart';
import '../../core/multiplayer/invite_service.dart';
import '../../core/multiplayer/room_service.dart';

/// Flux des invitations reçues pour le menu (#1741). Créé une seule fois, pour
/// ne pas réabonner Firestore à chaque reconstruction du menu.
class InviteFeed {
  const InviteFeed({required this.stream, required this.onDecline});

  final Stream<List<FriendInvite>> stream;
  final Future<void> Function(FriendInvite invite) onDecline;
}

InviteFeed? _liveFeed;

/// Flux réel, branché sur Firestore et la connexion anonyme. Une seule instance.
InviteFeed liveInviteFeed() => _liveFeed ??= _buildLiveFeed();

InviteFeed _buildLiveFeed() {
  final db = FirebaseFirestore.instance;
  final gateway = FirestoreInviteGateway(db: db);
  final service = InviteService(
    invites: gateway,
    rooms: RoomService(gateway: FirestoreRoomGateway(db: db)),
  );
  final uid = firebaseAnonymousSignIn();
  final stream = Stream.fromFuture(uid).asyncExpand((id) {
    if (id == null) return const Stream<List<FriendInvite>>.empty();
    return gateway.watch(id);
  });
  return InviteFeed(
    stream: stream,
    onDecline: (invite) async {
      final id = await uid;
      if (id == null) return;
      await service.decline(uid: id, invite: invite);
    },
  );
}
