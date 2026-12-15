import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_code_store.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/features/friends/invite_feed.dart';
import 'package:kahwetne/features/friends/live_friends_screen.dart';

/// Graphe d'amis vide : seuls les flux vides servent ici.
class _FakeGraph implements FriendGraph {
  @override
  Stream<List<String>> friendsOf(String uid) => Stream.value(const []);

  @override
  Stream<List<String>> incomingFrom(String uid) => Stream.value(const []);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeCodes implements FriendCodeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  testWidgets('accepter ferme l ecran avec le code de salle', (tester) async {
    final invite = FriendInvite(
      id: 'a_chkobba',
      fromUid: 'a',
      game: 'chkobba',
      roomId: 'r1',
      expiresAt: DateTime(2030),
    );
    final feed = InviteFeed(
      stream: Stream.value([invite]),
      onDecline: (_) async {},
      onAccept: (_, __) async => 'ROOM1',
    );
    String? popped;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              popped = await Navigator.of(context).push<String>(
                MaterialPageRoute<String>(
                  builder: (_) => LiveFriendsScreen(
                    uid: 'me',
                    service: FriendRequestService(graph: _FakeGraph()),
                    codes: FriendCodeStore(repo: _FakeCodes()),
                    initialCode: 'ABC',
                    inviteFeed: feed,
                  ),
                ),
              );
            },
            child: const Text('ouvrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tab-invites')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('invite-accept')));
    await tester.pumpAndSettle();

    expect(popped, 'ROOM1');
  });

  testWidgets('avec onRoomCode, accepter renvoie le code sans fermer l ecran (#1811)', (
    tester,
  ) async {
    final invite = FriendInvite(
      id: 'a_chkobba',
      fromUid: 'a',
      game: 'chkobba',
      roomId: 'r1',
      expiresAt: DateTime(2030),
    );
    final feed = InviteFeed(
      stream: Stream.value([invite]),
      onDecline: (_) async {},
      onAccept: (_, __) async => 'ROOM1',
    );
    String? received;

    await tester.pumpWidget(
      MaterialApp(
        home: LiveFriendsScreen(
          uid: 'me',
          service: FriendRequestService(graph: _FakeGraph()),
          codes: FriendCodeStore(repo: _FakeCodes()),
          initialCode: 'ABC',
          inviteFeed: feed,
          onRoomCode: (code) {
            received = code;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('tab-invites')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('invite-accept')));
    await tester.pumpAndSettle();

    expect(received, 'ROOM1');
    expect(find.byKey(const Key('tab-invites')), findsOneWidget);
  });
}
