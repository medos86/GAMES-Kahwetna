import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../core/strings.dart';
import '../core/theme/comic_palette.dart';
import 'avatar_view.dart';
import 'comic_button.dart';
import 'result_dialog.dart';
import 'win_celebration.dart';

/// Une ligne du classement final : un joueur (ou une équipe), son total, et s'il a gagné.
class GameEndStanding {
  const GameEndStanding({
    required this.name,
    required this.score,
    this.winner = false,
    this.avatarId,
  });

  final String name;

  /// Total affiché tel quel, par ex. « 45 pts » ou « 11 ».
  final String score;
  final bool winner;

  /// Avatar affiché à gauche du nom ; sans avatar, la ligne reste textuelle.
  final String? avatarId;
}

/// Écran de fin de partie (issue #1729), commun à Chkobba, Belote et Domino :
/// gros score, gif gagné ou perdu (fond transparent), deux boutons seulement
/// (Rejouer, Quitter). Quitter sort directement, sans seconde confirmation.
///
/// [prefix] nomme le dossier et les fichiers d'image : `assets/images/<prefix>_end/`
/// `<prefix>_win.webp` ou `<prefix>_lose.webp`.
class GameEndCard extends StatelessWidget {
  const GameEndCard({
    super.key,
    required this.won,
    required this.score,
    required this.prefix,
    required this.onReplay,
    this.subtitle,
    this.revealed,
    this.title,
    this.standings,
  });

  final bool won;

  /// Score final affiché en très grand, par ex. « 11 – 7 ».
  final String score;

  /// Préfixe des images de fin : `chkobba`, `belote` ou `domino`.
  final String prefix;

  final VoidCallback onReplay;
  final String? subtitle;

  /// Classement final : une ligne par joueur avec son total, pour que chacun voie son score.
  final List<GameEndStanding>? standings;

  /// Titre de la bande ; par défaut « Victoire » ou « Défaite » selon [won].
  final String? title;

  /// Issue #932 : l'animation de fête attend la fin de la pub.
  final ValueListenable<bool>? revealed;

  /// Chemin de l'image de fin selon l'issue.
  static String assetFor(String prefix, bool won) =>
      'assets/images/${prefix}_end/${prefix}_${won ? 'win' : 'lose'}.webp';

  @override
  Widget build(BuildContext context) {
    final card = ResultDialog(
      title: title ?? (won ? Strings.victory : Strings.defeat),
      accent: won ? ComicPalette.gold : ComicPalette.yellow,
      children: [
        Center(
          child: Text(
            score,
            key: const ValueKey('game-end:score'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Bangers',
              fontSize: 64,
              letterSpacing: 2,
              color: ComicPalette.ink,
            ),
          ),
        ),
        if (subtitle != null)
          Center(
            child: Text(
              subtitle!,
              style: const TextStyle(
                color: ComicPalette.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        if (standings != null && standings!.isNotEmpty)
          _StandingsList(standings: standings!),
        const SizedBox(height: 8),
        Center(
          child: SizedBox(
            height: 180,
            child: Image.asset(
              assetFor(prefix, won),
              key: const ValueKey('game-end:gif'),
              gaplessPlayback: true,
              fit: BoxFit.contain,
              semanticLabel: won ? Strings.victory : Strings.defeat,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      ],
      actions: [
        ComicButton(
          label: Strings.replay,
          variant: ComicButtonVariant.primary,
          onPressed: onReplay,
        ),
        ComicButton(
          label: Strings.exitLeave,
          variant: ComicButtonVariant.neutral,
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );

    final gate = revealed;
    // Les confettis ne captent pas les touches : les boutons restent cliquables.
    final celebration = IgnorePointer(child: WinCelebration(won: won));
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        card,
        Positioned.fill(
          child: gate == null
              ? celebration
              : ValueListenableBuilder<bool>(
                  valueListenable: gate,
                  builder: (context, shown, _) =>
                      shown ? celebration : const SizedBox.shrink(),
                ),
        ),
      ],
    );
  }
}

/// Tableau des totaux de tous les joueurs, le gagnant en tête (gras, couleur or).
class _StandingsList extends StatelessWidget {
  const _StandingsList({required this.standings});

  final List<GameEndStanding> standings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        key: const ValueKey('game-end:standings'),
        children: [
          for (final s in standings)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  if (s.avatarId != null) ...[
                    AvatarView(
                      key: ValueKey('game-end:avatar:${s.name}'),
                      avatarId: s.avatarId!,
                      size: 36,
                      semanticLabel: s.name,
                      isActive: s.winner,
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Text(
                      s.name,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ComicPalette.ink,
                        fontWeight:
                            s.winner ? FontWeight.w900 : FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    s.score,
                    key: ValueKey('game-end:standing:${s.name}'),
                    style: TextStyle(
                      fontFamily: 'Bangers',
                      fontSize: 22,
                      letterSpacing: 1,
                      color: s.winner ? ComicPalette.gold : ComicPalette.ink,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
