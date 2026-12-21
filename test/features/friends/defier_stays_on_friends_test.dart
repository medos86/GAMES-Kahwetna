import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/presence_fakes.dart';
import 'package:kahwetne/core/multiplayer/friend_code_store.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/multiplayer/room_snapshot.dart';
import 'package:kahwetne/features/chkobba/online/waiting_countdown.dart';
import 'package:kahwetne/features/friends/live_friends_screen.dart';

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
  final List<String> created = [];
  final List<String> deleted = [];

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
    created.add(code);
    return true;
  }

  @override
  Future<JoinOutcome> joinRoom(
    String code,
    String uid,
    String playerId,
    String name,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<void> deleteRoom(String code) async {
    deleted.add(code);
  }
}

void main() {
  testWidgets('Délai dépassé : la salle est supprimée', (tester) async {
    final rooms = _RoomGateway();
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
          watchRoom: (_) => const Stream.empty(),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();
    expect(rooms.created, hasLength(1));

    await tester.pump(const Duration(seconds: 60));
    expect(rooms.deleted, rooms.created);
    expect(find.text('Pas de réponse'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets("Défier garde l'écran Amis", (tester) async {
    final room = StreamController<RoomSnapshot?>();
    final opened = <String>[];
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
            rooms: RoomService(gateway: _RoomGateway()),
            presence: const AlwaysOnlinePresence(),
            decliner: const NoopRoomDecliner(),
          ),
          loadName: () async => 'Moi',
          loadOnlineId: () async => 'pid',
          watchRoom: (_) => room.stream,
          onRoomCode: opened.add,
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();

    // Reste sur l'écran : compte à rebours visible, aucune salle ouverte.
    expect(find.byType(WaitingCountdown), findsOneWidget);
    expect(find.byKey(const Key('friend-invite')), findsOneWidget);
    expect(opened, isEmpty);

    // L'ami accepte : la salle est pleine et démarre.
    room.add(const RoomSnapshot(players: ['me', 'alice'], status: 'playing'));
    await tester.pump();
    expect(opened, hasLength(1));

    await room.close();
    await tester.pumpWidget(const SizedBox());
  });
}
