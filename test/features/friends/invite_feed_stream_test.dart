import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:kahwetne/core/multiplayer/invite_service.dart';
import 'package:kahwetne/features/friends/invite_feed.dart';

final _invite = FriendInvite(
  id: 'a_Chkobba',
  fromUid: 'a',
  game: 'Chkobba',
  roomId: 'r1',
  expiresAt: DateTime(2030),
);

/// Passerelle qui émet une invitation pour chaque uid demandé.
class _FakeGateway implements InviteGateway {
  @override
  Stream<List<FriendInvite>> watch(String uid) async* {
    yield [_invite];
  }

  @override
  Future<InviteWrite> write(String targetUid, FriendInvite invite) =>
      throw UnimplementedError();

  @override
  Future<void> delete(String uid, String inviteId) async {}

  @override
  Future<bool> isFriend(String uid, String otherUid) async => true;
}

void main() {
  test('le flux peut être écouté deux fois (#1798)', () async {
    final stream = inviteStreamFor(Future.value('alice'), _FakeGateway());

    final first = await stream.first;
    // Un second abonnement ne doit pas lever « Stream has already been listened to ».
    final second = await stream.first;

    expect(first, [_invite]);
    expect(second, [_invite]);
  });

  test('sans uid, le flux est vide', () async {
    final stream = inviteStreamFor(Future.value(null), _FakeGateway());
    expect(await stream.toList(), isEmpty);
  });

  test(
    'sans uid, le flux émet une liste vide au lieu de rester muet',
    () async {
      final stream = inviteStreamFor(Future.value(null), _FakeGateway());

      expect(await stream.first, isEmpty);
    },
  );
}
