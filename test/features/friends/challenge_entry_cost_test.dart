import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/presence_fakes.dart';
import 'package:kahwetne/core/multiplayer/friend_code_store.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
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

/// Compte les salles créées : sans pièces, aucune salle ne doit l'être (#1906).
class _RoomGateway implements RoomGateway {
  int created = 0;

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
    created++;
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

class _Wallet implements WalletSource {
  _Wallet(this.balance);
  final int balance;

  @override
  Stream<WalletState> watch() =>
      Stream.value(WalletState(balance: balance, adsToday: 0));
}

Future<_RoomGateway> _pumpFriends(WidgetTester tester, int balance) async {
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
        onRoomCode: (_) {},
        wallet: _Wallet(balance),
      ),
    ),
  );
  await tester.pump();
  return rooms;
}

void main() {
  testWidgets('sans pièces : défier ouvre la confirmation, sans créer de salle',
      (tester) async {
    final rooms = await _pumpFriends(tester, 0);

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const ValueKey('watch-for-coins')), findsOneWidget);
    expect(rooms.created, 0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('avec assez de pièces : confirmer envoie le défi',
      (tester) async {
    final rooms = await _pumpFriends(tester, 30);

    await tester.tap(find.byKey(const Key('friend-invite')));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('play-online')), findsOneWidget);
    expect(rooms.created, 0);

    await tester.tap(find.byKey(const ValueKey('play-online')));
    await tester.pump();
    await tester.pump();

    expect(rooms.created, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
