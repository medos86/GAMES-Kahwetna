import 'package:flutter/material.dart';

import '../../core/multiplayer/invite_service.dart';
import '../../core/theme/game_style.dart';

/// Onglet « Invitations » de l'écran Amis (issue #1741) : invitations reçues
/// en direct, avec Rejoindre et Refuser sur chaque ligne.
class InvitesTab extends StatelessWidget {
  const InvitesTab({
    super.key,
    required this.invites,
    required this.onAccept,
    required this.onDecline,
  });

  /// Flux des invitations reçues (voir InviteFeed.stream). Null : aucune.
  final Stream<List<FriendInvite>>? invites;

  /// Appelé avec l'invitation que le joueur accepte ou refuse.
  final ValueChanged<FriendInvite> onAccept;
  final ValueChanged<FriendInvite> onDecline;

  @override
  Widget build(BuildContext context) {
    final source = invites;
    if (source == null) return const _Empty();
    return StreamBuilder<List<FriendInvite>>(
      stream: source,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(key: Key('invites-loading')),
          );
        }
        final list = snapshot.data!;
        if (list.isEmpty) return const _Empty();
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final invite = list[index];
            return _InviteRow(
              game: invite.game,
              onAccept: () => onAccept(invite),
              onDecline: () => onDecline(invite),
            );
          },
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      key: Key('invites-empty'),
      child: Text(
        'Aucune invitation en attente.',
        textAlign: TextAlign.center,
      ),
    );
  }
}

class _InviteRow extends StatelessWidget {
  const _InviteRow({
    required this.game,
    required this.onAccept,
    required this.onDecline,
  });

  final String game;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final style = GameStyle.current;
    return Container(
      key: const Key('invite-row'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: style.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: style.outline, width: 3),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "Un ami t'invite à jouer au $game",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            key: const Key('invite-decline'),
            onPressed: onDecline,
            child: const Text('Refuser'),
          ),
          ElevatedButton(
            key: const Key('invite-accept'),
            onPressed: onAccept,
            child: const Text('Rejoindre'),
          ),
        ],
      ),
    );
  }
}
