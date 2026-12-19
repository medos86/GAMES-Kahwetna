import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_invites.dart';

InviteRefusal? check({
  String sender = 'alice',
  String target = 'bob',
  bool friends = true,
  bool blocked = false,
  bool pending = false,
  bool online = true,
}) {
  return inviteRefusal(
    senderUid: sender,
    targetUid: target,
    areFriends: friends,
    targetBlockedSender: blocked,
    pendingForSameGame: pending,
    targetOnline: online,
  );
}

void main() {
  test('une invitation entre amis est acceptée', () {
    expect(check(), isNull);
  });

  test('on ne s\'invite pas soi-même', () {
    expect(check(sender: 'alice', target: 'alice'), InviteRefusal.self);
  });

  test('une invitation sans amitié est refusée', () {
    expect(check(friends: false), InviteRefusal.notFriends);
  });

  test('un joueur qui a bloqué l\'expéditeur ne reçoit rien', () {
    expect(check(blocked: true), InviteRefusal.blockedByTarget);
  });

  test('ami hors ligne : refus targetOffline', () {
    expect(check(online: false), InviteRefusal.targetOffline);
  });

  test('une seule invitation en attente par jeu', () {
    expect(check(pending: true), InviteRefusal.alreadyPending);
  });

  test('l\'identifiant est propre à l\'expéditeur et au jeu', () {
    expect(inviteId(fromUid: 'alice', game: 'rami'), 'alice_rami');
    expect(
      inviteId(fromUid: 'alice', game: 'rami'),
      isNot(inviteId(fromUid: 'alice', game: 'chkobba')),
    );
  });

  test('l\'invitation expire après 5 minutes', () {
    final created = DateTime(2026, 12, 14, 9);
    final justBefore = created.add(const Duration(minutes: 4, seconds: 59));
    final atLimit = created.add(const Duration(minutes: 5));
    expect(isInviteExpired(createdAt: created, now: justBefore), isFalse);
    expect(isInviteExpired(createdAt: created, now: atLimit), isTrue);
  });
}
