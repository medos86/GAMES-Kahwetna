import 'package:flutter/material.dart';

import '../../core/theme/game_style.dart';

/// Onglet « Amis » de l'écran Amis (issue #1741) : liste en direct des amis,
/// avec un bouton pour inviter (si [onInvite] est fourni) et un bouton pour
/// retirer un ami. Sans amis, un message d'aide s'affiche.
class FriendsTab extends StatelessWidget {
  const FriendsTab({
    super.key,
    required this.friends,
    this.onRemove,
    this.onInvite,
    this.nameOf,
  });

  /// Pseudo d'un ami (issue #1802). Null ou pseudo inconnu : « Joueur ».
  final Future<String?> Function(String uid)? nameOf;

  /// Flux des identifiants amis (voir FriendGraph.friendsOf).
  final Stream<List<String>> friends;

  /// Appelé quand le joueur retire l'ami [friendUid]. Null : pas de bouton Retirer (#1817).
  final ValueChanged<String>? onRemove;

  /// Appelé quand le joueur invite l'ami [friendUid]. Null : pas de bouton.
  final ValueChanged<String>? onInvite;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<String>>(
      stream: friends,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(key: Key('friends-loading')),
          );
        }
        final list = snapshot.data!;
        if (list.isEmpty) {
          return const Center(
            key: Key('friends-empty'),
            child: Text(
              "Pas encore d'amis. Partagez votre code pour en ajouter.",
              textAlign: TextAlign.center,
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final uid = list[index];
            return _FriendRow(
              uid: uid,
              nameOf: nameOf,
              onRemove: onRemove == null ? null : () => onRemove!(uid),
              onInvite: onInvite == null ? null : () => onInvite!(uid),
            );
          },
        );
      },
    );
  }
}

class _FriendRow extends StatelessWidget {
  const _FriendRow({
    required this.uid,
    required this.onRemove,
    this.nameOf,
    this.onInvite,
  });

  final String uid;
  final Future<String?> Function(String uid)? nameOf;
  final VoidCallback? onRemove;
  final VoidCallback? onInvite;

  @override
  Widget build(BuildContext context) {
    final style = GameStyle.current;
    return Container(
      key: const Key('friend-row'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.outline, width: 3),
      ),
      child: Row(
        children: [
          Expanded(
            child: FutureBuilder<String?>(
              future: nameOf?.call(uid),
              builder: (context, snapshot) {
                final name = snapshot.data;
                return Text(
                  name == null || name.isEmpty ? 'Joueur' : name,
                  key: const Key('friend-name'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                );
              },
            ),
          ),
          if (onInvite != null)
            TextButton(
              key: const Key('friend-invite'),
              onPressed: onInvite,
              child: const Text('Défier'),
            ),
          if (onRemove != null)
            TextButton(
              key: const Key('friend-remove'),
              onPressed: onRemove,
              child: const Text('Retirer'),
            ),
        ],
      ),
    );
  }
}
