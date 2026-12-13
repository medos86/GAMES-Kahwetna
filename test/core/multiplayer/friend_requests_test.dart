import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_requests.dart';

FriendRequestRefusal? check({
  String sender = 'alice',
  String target = 'bob',
  int senderCount = 0,
  int targetCount = 0,
  bool friends = false,
  bool blocked = false,
}) {
  return friendRequestRefusal(
    senderUid: sender,
    targetUid: target,
    senderFriendCount: senderCount,
    targetFriendCount: targetCount,
    alreadyFriends: friends,
    targetBlockedSender: blocked,
  );
}

void main() {
  test('une demande valide n\'est pas refusée', () {
    expect(check(), isNull);
  });

  test('on ne s\'ajoute pas soi-même', () {
    expect(
      check(sender: 'alice', target: 'alice'),
      FriendRequestRefusal.self,
    );
  });

  test('deux amis ne se redemandent pas', () {
    expect(check(friends: true), FriendRequestRefusal.alreadyFriends);
  });

  test('un joueur bloqué ne reçoit plus de demande', () {
    expect(check(blocked: true), FriendRequestRefusal.blockedByTarget);
  });

  test('le plafond de 20 amis bloque l\'expéditeur et le destinataire', () {
    expect(check(senderCount: kMaxFriends), FriendRequestRefusal.senderFull);
    expect(check(targetCount: kMaxFriends), FriendRequestRefusal.targetFull);
  });

  test('19 amis laisse encore la place', () {
    final almost = kMaxFriends - 1;
    expect(check(senderCount: almost, targetCount: almost), isNull);
  });

  test('le plafond est de 20 amis', () {
    expect(kMaxFriends, 20);
  });

  test('acceptation refusée si l\'un des deux joueurs est au plafond', () {
    expect(
      canAcceptFriendRequest(acceptorFriendCount: 20, requesterFriendCount: 3),
      isFalse,
    );
    expect(
      canAcceptFriendRequest(acceptorFriendCount: 3, requesterFriendCount: 20),
      isFalse,
    );
    expect(
      canAcceptFriendRequest(acceptorFriendCount: 3, requesterFriendCount: 3),
      isTrue,
    );
  });
}
