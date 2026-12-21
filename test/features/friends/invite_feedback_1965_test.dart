import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/presence_fakes.dart';
import 'package:kahwetne/core/multiplayer/friend_code_store.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/friends/live_friends_screen.dart';

// Issue #1965 : un envoi refusé ou sans pièces doit être visible, sans crash
// quand aucun ScaffoldMessenger n'est au-dessus de l'écran Amis.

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
  InviteWrite result = InviteWrite.refused;
  @override
  Future<InviteWrite> write(String targetUid, FriendInvite invite) async =>
      result;
  @override
  Future<void> delete(String uid, String inviteId) async {}
  @override
  Future<bool> isFriend(String uid, String otherUid) async => true;
  @override
  Stream<List<FriendInvite>> watch(String uid) => const Stream.empty();
}

class _RoomGateway implements RoomGateway {
  _RoomGateway({this.throwNotEnough = false});
  final bool throwNotEnough;
  final List<String> cancelled = [];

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
    if (throwNotEnough) throw const NotEnoughCoinsException();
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
  Future<void> deleteRoom(String code) async => cancelled.add(code);
}

Future<void> _pump(
  WidgetTester tester, {
  required _InviteGateway inviteGateway,
  required _RoomGateway rooms,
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
          invites: inviteGateway,
          rooms: RoomService(gateway: rooms),
          presence: const AlwaysOnlinePresence(),
          decliner: const NoopRoomDecliner(),
        ),
        loadName: () async => 'Moi',
        loadOnlineId: () async => 'pid',
        watchRoom: (_) => const Stream.empty(),
        onRoomCode: (_) {},
      ),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('un envoi refusé affiche le message et annule la salle',
      (tester) async {
    final rooms = _RoomGateway();
    await _pump(tester, inviteGateway: _InviteGateway(), rooms: rooms);

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();

    expect(find.text(Strings.inviteNotSent), findsOneWidget);
    expect(rooms.cancelled, hasLength(1));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('pièces insuffisantes : message affiché, pas de crash',
      (tester) async {
    await _pump(
      tester,
      inviteGateway: _InviteGateway()..result = InviteWrite.written,
      rooms: _RoomGateway(throwNotEnough: true),
    );

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();

    expect(find.text(Strings.walletNotEnough), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
