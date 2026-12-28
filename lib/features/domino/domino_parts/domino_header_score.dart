part of '../domino_screen.dart';

class _Header extends StatelessWidget {
  const _Header({
    required this.difficulty,
    required this.unit,
    required this.round,
    required this.target,
    required this.onMenu,
    this.onScores,
  });

  final Difficulty difficulty;
  final double unit;
  final int round;
  final int target;
  final VoidCallback onMenu;

  /// Ouvre le panneau des scores au toucher de la coupe (#1084).
  final VoidCallback? onScores;

  @override
  Widget build(BuildContext context) {
    return GameHeader(
      unit: unit,
      onMenu: onMenu,
      center: Expanded(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: unit * 0.5),
          child: Column(
            children: [
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                children: [
                  Text(
                    'Manche $round',
                    style: TextStyle(
                      fontSize: unit * 0.8,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      shadows: const [
                        Shadow(
                          offset: Offset(1, 2),
                          color: ComicPalette.ink,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      // Trophée réduit à la place restante au lieu de déborder en arabe.
      trailing: FittedBox(
        fit: BoxFit.scaleDown,
        child: TrophyBadge(
          target: target,
          size: unit * 3,
          tint: difficultyTint(difficulty),
          onTap: onScores,
        ),
      ),
    );
  }
}

/// État visuel de l'avatar d'un joueur (issue #555) : neutre pendant la manche,
/// heureux pour le gagnant de la manche, fâché pour l'autre.
AvatarState dominoAvatarState(DominoState game, Player player) {
  final winner = game.roundWinner;
  return gameAvatarState(
    seat: player.index,
    finished: winner != null,
    winners: winner == null ? const [] : [winner.index],
  );
}

/// Taille de l'avatar inactif et de l'avatar du joueur dont c'est le tour, en dp.
/// Mêmes tailles que le Chkobba (`_SidePanel`).
const double _seatAvatarActiveSize = 40;

/// Coin d'un joueur : avatar en médaillon, puis pastille du score.
/// Pas de pseudo affiché (issue Domino : retrait de « Vous » / « Adv. »).
class _ScoreBox extends StatelessWidget {
  const _ScoreBox({
    required this.label,
    required this.value,
    required this.color,
    required this.active,
    required this.unit,
    required this.avatarId,
    required this.avatarState,
    this.horizontal = false,
    this.footer,
  });

  /// Vrai : avatar et pastilles en rangée (#1052). Faux : en colonne (ancien rendu).
  final bool horizontal;

  /// Contenu sous le score (en ligne : mes pièces). Null hors ligne.
  final Widget? footer;

  /// Pseudo affiché sous l'avatar.
  final String label;
  final int value;
  final Color color;
  final bool active;
  final double unit;

  // Avatar du joueur et son état (issue #555).
  final String avatarId;
  final AvatarState avatarState;

  @override
  Widget build(BuildContext context) {
    final avatar = TurnAvatar(
      tone: color,
      active: active,
      avatarId: avatarId,
      state: avatarState,
      semanticLabel: label,
      // Même taille pour les deux joueurs, actif ou non (#1039).
      baseSize: _seatAvatarActiveSize,
      activeSize: _seatAvatarActiveSize,
    );
    // Anneau 3D couleur du joueur, comme au Chkobba.
    final ring = ReactionAnchor(
      seat: label == t('you') ? 0 : 1,
      child: PlayerRing(color: color, child: avatar),
    );
    return Semantics(
      container: true,
      label: tf('sScoreOf', {
        'who': label == t('you') ? t('youLower') : t('opponent'),
        'v': '$value',
      }),
      excludeSemantics: true,
      // Disposition horizontale (#1052) : médaillon à gauche, pastilles à droite.
      // Une seule rangée de hauteur gagne de la place au tapis (#1051).
      child: horizontal
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: _seatAvatarActiveSize + 8,
                  height: _seatAvatarActiveSize + 8,
                  child: Center(child: ring),
                ),
                const SizedBox(width: 6),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ScorePill(score: value, color: color),
                    if (footer != null) ...[const SizedBox(height: 4), footer!],
                  ],
                ),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: _seatAvatarActiveSize + 8,
                  height: _seatAvatarActiveSize + 8,
                  child: Center(child: ring),
                ),
                const SizedBox(height: 4),
                ScorePill(score: value, color: color),
                if (footer != null) ...[const SizedBox(height: 4), footer!],
              ],
            ),
    );
  }
}

/// Pastille du score, comme au Chkobba : fond blanc, chiffre à la couleur du joueur.
