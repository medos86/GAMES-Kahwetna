import 'package:flutter/material.dart';

import '../../core/i18n/app_language.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../widgets/comic/comic_panel.dart';
import '../../widgets/comic_button.dart';
import '../chkobba/online/waiting_countdown.dart';

/// Écran d'attente d'un défi envoyé (#1977) : case de BD avec spinner, compte à rebours
/// et bouton Annuler. [onExpired] est appelé quand le délai se termine sans réponse.
class ChallengeWaitingCard extends StatelessWidget {
  const ChallengeWaitingCard({
    super.key,
    required this.onCancel,
    required this.onExpired,
    this.friendName,
    this.seconds = waitingCountdownSeconds,
    this.offline = false,
  });

  /// Pseudo de l'ami défié, ou null si inconnu.
  final String? friendName;
  final VoidCallback onCancel;
  final VoidCallback onExpired;
  final int seconds;

  /// Vrai quand la connexion temps réel est coupée (#1982).
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final name = friendName;
    final waitingText = name == null || name.isEmpty
        ? Strings.challengeWaitingAny
        : tf('challengeWaitingFor', {'name': name});
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ComicPanel(
        color: ComicPalette.gold,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Strings.challengeTitle,
              key: const Key('challenge-title'),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 20,
                color: ComicPalette.ink,
              ),
            ),
            const SizedBox(height: 12),
            WaitingCountdown(
              seconds: seconds,
              onExpired: onExpired,
              showSpinner: false,
            ),
            const SizedBox(height: 12),
            if (offline) ...[
              Text(
                Strings.connectionLost,
                key: const Key('challenge-offline'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: ComicPalette.red,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Text(
              waitingText,
              key: const Key('challenge-waiting-text'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ComicPalette.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            ComicButton(
              key: const Key('challenge-cancel'),
              label: Strings.challengeCancel,
              variant: ComicButtonVariant.danger,
              onPressed: onCancel,
            ),
          ],
        ),
      ),
    );
  }
}
