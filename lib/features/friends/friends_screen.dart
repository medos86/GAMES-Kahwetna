import 'package:flutter/material.dart';

import '../../core/multiplayer/invite_service.dart';
import '../../core/multiplayer/friend_request_service.dart';
import 'add_friend_field.dart';
import 'friend_code_card.dart';
import 'friends_tab.dart';
import 'invites_tab.dart';
import 'requests_tab.dart';

void _noopInvite(FriendInvite _) {}

/// Écran Amis unique (issue #1741) : onglets Amis, Demandes et Invitations,
/// avec la carte du code d'ami au-dessus de la liste. Les données arrivent par
/// flux et par callbacks, pour que l'écran reste sans Firebase et testable.
class FriendsScreen extends StatelessWidget {
  const FriendsScreen({
    super.key,
    required this.friends,
    required this.incoming,
    required this.onRemove,
    required this.onAccept,
    required this.onDecline,
    this.code,
    this.onRegenerate,
    this.onInvite,
    this.invites,
    this.onAcceptInvite,
    this.onDeclineInvite,
    this.onAddByCode,
    this.nameOf,
  });

  /// Pseudo d'un ami (issue #1802). Null : « Joueur » à la place.
  final Future<String?> Function(String uid)? nameOf;

  final Stream<List<String>> friends;
  final Stream<List<String>> incoming;
  final ValueChanged<String> onRemove;
  final ValueChanged<String> onAccept;
  final ValueChanged<String> onDecline;

  /// Code d'ami affiché dans la carte, ou null tant qu'il n'est pas prêt.
  final String? code;
  final VoidCallback? onRegenerate;

  /// Invitation d'un ami à jouer (Chkobba pour l'instant). Null : pas de bouton.
  final ValueChanged<String>? onInvite;

  /// Invitations reçues et leurs actions. Null : l'onglet reste vide.
  final Stream<List<FriendInvite>>? invites;
  final ValueChanged<FriendInvite>? onAcceptInvite;
  final ValueChanged<FriendInvite>? onDeclineInvite;

  /// Envoi d'une demande par code d'ami. Null : pas de champ.
  final Future<SendOutcome> Function(String code)? onAddByCode;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Amis'),
          bottom: const TabBar(
            tabs: [
              Tab(key: Key('tab-friends'), text: 'Amis'),
              Tab(key: Key('tab-requests'), text: 'Demandes'),
              Tab(key: Key('tab-invites'), text: 'Invitations'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                if (code != null)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FriendCodeCard(
                      code: code!,
                      onRegenerate: onRegenerate ?? () {},
                    ),
                  ),
                if (onAddByCode != null) AddFriendField(onSubmit: onAddByCode!),
                Expanded(
                  child: FriendsTab(
                    friends: friends,
                    onRemove: onRemove,
                    onInvite: onInvite,
                    nameOf: nameOf,
                  ),
                ),
              ],
            ),
            RequestsTab(
              incoming: incoming,
              onAccept: onAccept,
              onDecline: onDecline,
            ),
            InvitesTab(
              invites: invites,
              onAccept: onAcceptInvite ?? _noopInvite,
              onDecline: onDeclineInvite ?? _noopInvite,
            ),
          ],
        ),
      ),
    );
  }
}
