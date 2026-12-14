import 'package:flutter/material.dart';

import 'friend_code_card.dart';
import 'friends_tab.dart';
import 'requests_tab.dart';

/// Écran Amis unique (issue #1741) : onglets Amis et Demandes, avec la carte
/// du code d'ami au-dessus de la liste. Les données arrivent par flux et par
/// callbacks, pour que l'écran reste sans Firebase et testable.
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
  });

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

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Amis'),
          bottom: const TabBar(
            tabs: [
              Tab(key: Key('tab-friends'), text: 'Amis'),
              Tab(key: Key('tab-requests'), text: 'Demandes'),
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
                Expanded(
                  child: FriendsTab(
                    friends: friends,
                    onRemove: onRemove,
                    onInvite: onInvite,
                  ),
                ),
              ],
            ),
            RequestsTab(
              incoming: incoming,
              onAccept: onAccept,
              onDecline: onDecline,
            ),
          ],
        ),
      ),
    );
  }
}
