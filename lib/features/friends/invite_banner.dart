import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';

import '../../core/multiplayer/invite_service.dart';

/// Bandeau d'invitation reçue (issues #1738 et #1741). Affiche la plus ancienne
/// invitation encore valide. Pas de pseudo affiché : seul le jeu est nommé,
/// pour rester discret sur l'écran d'accueil.
class InviteBanner extends StatelessWidget {
  const InviteBanner({
    super.key,
    required this.invites,
    required this.now,
    this.onAccept,
    required this.onDecline,
  });

  final List<FriendInvite> invites;
  final DateTime now;

  /// Null tant que l'acceptation n'est pas branchée : le bouton est alors masqué.
  final ValueChanged<FriendInvite>? onAccept;
  final ValueChanged<FriendInvite> onDecline;

  @override
  Widget build(BuildContext context) {
    final live = invites.where((i) => !now.isAfter(i.expiresAt)).toList();
    if (live.isEmpty) return const SizedBox.shrink();
    final invite = live.first;
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF059669),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black, width: 4),
        boxShadow: const [
          BoxShadow(color: Colors.black, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "Un ami t'invite à jouer au ${invite.game}",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () => onDecline(invite),
            child: Text(
              t('friendDecline'),
              style: TextStyle(color: Colors.white),
            ),
          ),
          if (onAccept != null)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF5C842),
                foregroundColor: Colors.black,
              ),
              onPressed: () => onAccept!(invite),
              child: Text(t('inviteJoin')),
            ),
        ],
      ),
    );
  }
}
