import '../../core/multiplayer/friend_invites.dart';
import '../../core/strings.dart';

/// Message affiché à l'expéditeur pour chaque motif de refus (#1976).
/// Un blocage reste sur le message générique : il ne doit pas être révélé.
String inviteRefusalText(InviteRefusal refusal) {
  return switch (refusal) {
    InviteRefusal.targetOffline => Strings.targetOffline,
    InviteRefusal.targetBusy => Strings.targetBusy,
    InviteRefusal.notFriends => Strings.inviteNotFriends,
    InviteRefusal.alreadyPending => Strings.invitePending,
    InviteRefusal.blockedByTarget => Strings.inviteNotSent,
    InviteRefusal.self => Strings.inviteNotSent,
  };
}
