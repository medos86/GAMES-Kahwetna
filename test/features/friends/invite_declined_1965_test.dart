import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/presence_fakes.dart';
import 'package:kahwetne/core/multiplayer/friend_code_store.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/friends/live_friends_screen.dart';

// Issue #1965 : l'expéditeur doit savoir qu'un ami a refusé, et un envoi bloqué
// par une réservation active doit dire pourquoi (pas « pièces insuffisantes »).

class _Graph implements FriendGraph {
  @override
  Stream<List<String>> friendsOf(String uid) => Stream.value(const ['alice']);
  @override
  Stream<List<String>> incomingFrom(String uid) => Stream.value(const []);
  @override
  Future<String?> ownerOfCode(String code) async => null;
  @override
  Future<bool> isFriend(String uid, String otherUid) async => true;
  @override
  Future<int> friendCount(String uid) async => 1;
  @override
  Future<bool> writeRequest(String toUid, String fromUid) async => true;
  @override
  Future<void> deleteRequest(String toUid, String fromUid) async {}
  @override
  Future<void> writeFriendship(String ownerUid, String friendUid) async {}
  @override
  Future<void> removeFriendship(String uid, String friendUid) async {}
  @override
  Future<void> setBlock(String uid, String blockedUid) async {}
}

class _Codes implements FriendCodeRepository {
  @override
  Future<String?> readOwn(String uid) async => 'ABC234';
  @override
  Future<bool> claim(String code, String uid) async => true;
  @override
  Future<void> writeOwn(String uid, String code) async {}
  @override
  Future<void> deactivate(String code) async {}
}

class _InviteGateway implements InviteGateway {
  @override
  Future<InviteWrite> write(String targetUid, FriendInvite invite) async =>
      InviteWrite.written;
  @override
  Future<void> delete(String uid, String inviteId) async {}
  @override
  Future<bool> isFriend(String uid, String otherUid) async => true;
  @override
  Stream<List<FriendInvite>> watch(String uid) => const Stream.empty();
}

class _RoomGateway implements RoomGateway {
  _RoomGateway({this.pending = false});
  final bool pending;

  @override
  Future<bool> createRoom(
    String code,
    String uid,
    String playerId,
    String name, {
    String gameId = 'chkobba',
    int? target,
    bool payAll = false,
  }) async {
    if (pending) throw const InvitePendingException();
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) =>
      throw UnimplementedError();

  @override
  Future<void> deleteRoom(String code) async {}
}

Future<void> _pump(
  WidgetTester tester, {
  required RoomGateway rooms,
  Stream<RoomSnapshot?> Function(String code)? watchRoom,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: LiveFriendsScreen(
        uid: 'me',
        service: FriendRequestService(graph: _Graph()),
        codes: FriendCodeStore(repo: _Codes(), generate: () => 'ZZZ999'),
        initialCode: 'ABC234',
        friendsOnly: true,
        invites: InviteService(
          invites: _InviteGateway(),
          rooms: RoomService(gateway: rooms),
          presence: const AlwaysOnlinePresence(),
          decliner: const NoopRoomDecliner(),
        ),
        loadName: () async => 'Moi',
        loadOnlineId: () async => 'pid',
        watchRoom: watchRoom,
        onRoomCode: (_) {},
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets("l'ami refuse : l'expéditeur est averti et cesse d'attendre",
      (tester) async {
    final room = StreamController<RoomSnapshot?>();
    addTearDown(room.close);
    await _pump(
      tester,
      rooms: _RoomGateway(),
      watchRoom: (_) => room.stream,
    );

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();

    // Salle en attente, puis marquée refusée par l'ami (#1975).
    room.add(const RoomSnapshot(players: ['me'], status: 'waiting'));
    await tester.pump();
    room.add(const RoomSnapshot(
      players: ['me'],
      status: 'waiting',
      declined: true,
    ));
    await tester.pump();
    await tester.pump();

    expect(find.text(Strings.inviteDeclined), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('salle supprimée sans refus : message « plus disponible »',
      (tester) async {
    final room = StreamController<RoomSnapshot?>();
    addTearDown(room.close);
    await _pump(
      tester,
      rooms: _RoomGateway(),
      watchRoom: (_) => room.stream,
    );

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();

    room.add(const RoomSnapshot(players: ['me'], status: 'waiting'));
    await tester.pump();
    room.add(null);
    await tester.pump();
    await tester.pump();

    expect(find.text(Strings.inviteGone), findsOneWidget);
    expect(find.text(Strings.inviteDeclined), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('réservation déjà active : message dédié, pas « pièces »',
      (tester) async {
    await _pump(tester, rooms: _RoomGateway(pending: true));

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();

    expect(find.text(Strings.invitePending), findsOneWidget);
    expect(find.text(Strings.walletNotEnough), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
