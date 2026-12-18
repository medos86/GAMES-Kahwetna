import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';
import '../../core/multiplayer/invite_service.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/game_style.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/comic_button.dart';

/// Bandeau d'invitation reçue (issues #1738 et #1741), en style BD.
/// Affiche la plus ancienne invitation encore valide. Pas de pseudo affiché :
/// seul le jeu est nommé, pour rester discret sur l'écran d'accueil.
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
    return Padding(
      padding: const EdgeInsets.all(12),
      child: ComicPanel(
        gradient: GameStyle.current.inviteGradient,
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'DÉFI !',
              style: TextStyle(
                fontFamily: 'Bangers',
                fontSize: 28,
                letterSpacing: 1,
                color: ComicPalette.gold,
              ),
            ),
            Text(
              "Un ami t'invite à jouer au ${invite.game}",
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: ComicPalette.paper,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ComicButton(
                  label: t('friendDecline'),
                  variant: ComicButtonVariant.neutral,
                  onPressed: () => onDecline(invite),
                ),
                if (onAccept != null) ...[
                  const SizedBox(width: 8),
                  ComicButton(
                    label: t('inviteJoin'),
                    onPressed: () => onAccept!(invite),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
