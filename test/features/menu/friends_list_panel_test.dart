import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_code_store.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/features/friends/friends_tab.dart';
import 'package:kahwetne/features/friends/live_friends_screen.dart';

class _FakeGraph implements FriendGraph {
  _FakeGraph({this.friends = const []});

  final List<String> friends;

  @override
  Future<String?> ownerOfCode(String code) async => null;
  @override
  Future<bool> isFriend(String uid, String otherUid) async => false;
  @override
  Future<int> friendCount(String uid) async => friends.length;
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
  @override
  Stream<List<String>> incomingFrom(String uid) => Stream.value(const []);
  @override
  Stream<List<String>> friendsOf(String uid) => Stream.value(friends);
}

class _FakeCodes implements FriendCodeRepository {
  @override
  Future<String?> readOwn(String uid) async => null;
  @override
  Future<bool> claim(String code, String uid) async => true;
  @override
  Future<void> writeOwn(String uid, String code) async {}
  @override
  Future<void> deactivate(String code) async {}
}

void main() {
  // #1817 : dans le panneau En ligne, la liste des amis n'a que Défier.
  testWidgets('liste d\'amis sans Retirer quand onRemove est nul (#1817)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendsTab(
            friends: Stream.value(const ['alice']),
            onInvite: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('friend-invite')), findsOneWidget);
    expect(find.byKey(const Key('friend-remove')), findsNothing);
  });

  testWidgets('Retirer reste affiché quand onRemove est fourni (#1817)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendsTab(
            friends: Stream.value(const ['alice']),
            onRemove: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('friend-remove')), findsOneWidget);
  });

  testWidgets('panneau En ligne : seulement la liste des amis (#1817)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LiveFriendsScreen(
            uid: 'me',
            service: FriendRequestService(
              graph: _FakeGraph(friends: const ['alice']),
            ),
            codes:
                FriendCodeStore(repo: _FakeCodes(), generate: () => 'ZZZ999'),
            initialCode: 'ABC234',
            friendsOnly: true,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('friend-row')), findsOneWidget);
    expect(find.byKey(const Key('tab-requests')), findsNothing);
    expect(find.text('ABC234'), findsNothing);
    expect(find.text('Retirer'), findsNothing);
  });
}
