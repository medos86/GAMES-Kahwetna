import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_code_store.dart';
import 'package:kahwetne/core/multiplayer/device_token_service.dart';
import 'package:kahwetne/core/multiplayer/device_tokens.dart';
import 'package:kahwetne/core/multiplayer/friend_request_service.dart';
import 'package:kahwetne/core/multiplayer/push_gateway.dart';
import 'package:kahwetne/features/friends/live_friends_screen.dart';

class _FakeGraph implements FriendGraph {
  _FakeGraph({this.friends = const [], this.incoming = const []});

  final List<String> friends;
  final List<String> incoming;
  final List<String> calls = [];

  @override
  Future<String?> ownerOfCode(String code) async => null;
  @override
  Future<bool> isFriend(String uid, String otherUid) async => false;
  @override
  Future<int> friendCount(String uid) async => friends.length;
  @override
  Future<bool> writeRequest(String toUid, String fromUid) async => true;
  @override
  Future<void> deleteRequest(String toUid, String fromUid) async {
    calls.add('deleteRequest:$toUid:$fromUid');
  }

  @override
  Future<void> writeFriendship(String ownerUid, String friendUid) async {
    calls.add('writeFriendship:$ownerUid:$friendUid');
  }

  @override
  Future<void> removeFriendship(String uid, String friendUid) async {
    calls.add('removeFriendship:$uid:$friendUid');
  }

  @override
  Future<void> setBlock(String uid, String blockedUid) async {}
  @override
  Stream<List<String>> incomingFrom(String uid) => Stream.value(incoming);
  @override
  Stream<List<String>> friendsOf(String uid) => Stream.value(friends);
}

class _FakeCodes implements FriendCodeRepository {
  final Map<String, String> owners = {};
  final Set<String> taken = {};

  @override
  Future<String?> readOwn(String uid) async => owners[uid];
  @override
  Future<bool> claim(String code, String uid) async {
    if (taken.contains(code)) return false;
    taken.add(code);
    return true;
  }

  @override
  Future<void> writeOwn(String uid, String code) async => owners[uid] = code;
  @override
  Future<void> deactivate(String code) async => taken.remove(code);
}

Future<_FakeGraph> pumpLive(
  WidgetTester tester, {
  List<String> friends = const [],
  List<String> incoming = const [],
  String initialCode = 'ABC234',
  String nextCode = 'ZZZ999',
}) async {
  final graph = _FakeGraph(friends: friends, incoming: incoming);
  final repo = _FakeCodes()..owners['me'] = initialCode;
  repo.taken.add(initialCode);
  await tester.pumpWidget(
    MaterialApp(
      home: LiveFriendsScreen(
        uid: 'me',
        service: FriendRequestService(graph: graph),
        codes: FriendCodeStore(repo: repo, generate: () => nextCode),
        initialCode: initialCode,
      ),
    ),
  );
  await tester.pump();
  return graph;
}

void main() {
  registerPushTests();
  testWidgets('affiche le code initial', (tester) async {
    await pumpLive(tester);
    expect(find.text('ABC234'), findsOneWidget);
  });

  testWidgets('Régénérer affiche le nouveau code', (tester) async {
    await pumpLive(tester);
    await tester.tap(find.text('Régénérer'));
    await tester.pumpAndSettle();
    expect(find.text('ZZZ999'), findsOneWidget);
    expect(find.text('ABC234'), findsNothing);
  });

  testWidgets('Retirer appelle removeFriendship pour soi', (tester) async {
    final graph = await pumpLive(tester, friends: const ['alice']);
    await tester.tap(find.byKey(const Key('friend-remove')));
    await tester.pump();
    expect(graph.calls, contains('removeFriendship:me:alice'));
  });

  testWidgets('Accepter écrit les deux amitiés et supprime la demande',
      (tester) async {
    final graph = await pumpLive(tester, incoming: const ['bob']);
    await tester.tap(find.byKey(const Key('tab-requests')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('request-accept')));
    await tester.pump();
    expect(graph.calls, contains('writeFriendship:me:bob'));
    expect(graph.calls, contains('writeFriendship:bob:me'));
    expect(graph.calls, contains('deleteRequest:me:bob'));
  });

  testWidgets('Refuser supprime la demande seulement', (tester) async {
    final graph = await pumpLive(tester, incoming: const ['bob']);
    await tester.tap(find.byKey(const Key('tab-requests')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('request-decline')));
    await tester.pump();
    expect(graph.calls, ['deleteRequest:me:bob']);
  });
}

class _FakePushGateway implements PushGateway {
  int requests = 0;

  @override
  Future<PushPermission> permission() async => PushPermission.notDetermined;

  @override
  Future<PushPermission> requestPermission() async {
    requests += 1;
    return PushPermission.granted;
  }

  @override
  Future<String?> token() async => 'tok-recipient';

  @override
  Stream<String> get tokenRefreshes => const Stream<String>.empty();
}

class _FakeTokenStore implements DeviceTokenStore {
  final List<String> saved = [];

  @override
  Future<void> save(String uid, String token, String locale) async {
    saved.add('$uid:$token');
  }

  @override
  Future<void> remove(String uid, String token) async {}
}

void registerPushTests() {
  testWidgets('ouvrir Amis enregistre le jeton', (tester) async {
    final gateway = _FakePushGateway();
    final store = _FakeTokenStore();
    final graph = _FakeGraph();
    final repo = _FakeCodes()..owners['me'] = 'ABC234';
    repo.taken.add('ABC234');
    await tester.pumpWidget(
      MaterialApp(
        home: LiveFriendsScreen(
          uid: 'me',
          service: FriendRequestService(graph: graph),
          codes: FriendCodeStore(repo: repo, generate: () => 'ZZZ999'),
          initialCode: 'ABC234',
          pushTokens: DeviceTokenService(
            gateway: gateway,
            registry: DeviceTokenRegistry(store: store),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(gateway.requests, 1);
    expect(store.saved, ['me:tok-recipient']);
  });
}
