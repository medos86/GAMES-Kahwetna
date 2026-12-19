import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_invites.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/friends/invite_messages.dart';

void main() {
  group('message par motif de refus (#1976)', () {
    test('ami hors ligne : « Joueur pas en ligne »', () {
      expect(
        inviteRefusalText(InviteRefusal.targetOffline),
        Strings.targetOffline,
      );
    });

    test('plus amis : message dédié', () {
      expect(
        inviteRefusalText(InviteRefusal.notFriends),
        Strings.inviteNotFriends,
      );
    });

    test('défi déjà en attente : message dédié', () {
      expect(
        inviteRefusalText(InviteRefusal.alreadyPending),
        Strings.invitePending,
      );
    });

    test('blocage : message générique, sans révéler le blocage', () {
      expect(
        inviteRefusalText(InviteRefusal.blockedByTarget),
        Strings.inviteNotSent,
      );
    });

    test('soi-même : message générique', () {
      expect(inviteRefusalText(InviteRefusal.self), Strings.inviteNotSent);
    });
  });
}
