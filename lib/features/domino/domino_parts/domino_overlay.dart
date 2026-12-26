part of '../domino_screen.dart';

/// Fait trembler son enfant quand [trigger] change (et qu'il est non nul).
class _ShakeOnTrigger extends StatelessWidget {
  const _ShakeOnTrigger({required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(trigger),
      tween: Tween(begin: trigger == 0 ? 0.0 : 1.0, end: 0.0),
      duration: const Duration(milliseconds: 380),
      builder: (context, v, child) => Transform.translate(
        offset: Offset(math.sin(v * math.pi * 4) * 8 * v, 0),
        child: child,
      ),
      child: child,
    );
  }
}

class _HandTile extends StatelessWidget {
  const _HandTile({
    super.key,
    required this.tile,
    required this.sm,
    required this.selected,
    required this.enabled,
    required this.onTap,
    this.hinted = false,
    this.hidden = false,
  });

  final DominoTile tile;
  final bool sm;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  // Indice du mode aidé : pierre à poser signalée.
  final bool hinted;

  // Pierre en route vers la main : case vide jusqu'à l'arrivée du vol (#1379).
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: tf('sTile', {'a': '${tile.a}', 'b': '${tile.b}'}) +
          (enabled ? t('sPlayable') : t('sNotPlayable')),
      onTap: onTap,
      pressedScale: 0.97,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.translationValues(0, selected ? -8 : 0, 0),
        child: Opacity(
          opacity: hidden ? 0 : 1,
          child: DominoFace(
            first: tile.a,
            second: tile.b,
            width: sm ? 44 : 36,
            height: sm ? 88 : 68,
            highlight: selected || hinted,
          ),
        ),
      ),
    );
  }
}

class DominoRoundOverlay extends StatelessWidget {
  const DominoRoundOverlay({
    super.key,
    required this.game,
    required this.onNext,
    required this.onRestart,
    required this.onMenu,
    this.avatarIds = const [],
    this.revealed,
    this.forfeited = false,
  });

  /// Partie en ligne finie par le départ d'un joueur (#2241).
  final bool forfeited;

  final DominoState game;
  final VoidCallback onNext;
  final VoidCallback onRestart;
  final VoidCallback onMenu;

  /// Issue #932 : animation de fin montée après la pub (voir RoundResultPanel).
  final ValueListenable<bool>? revealed;

  /// Avatars [joueur, adversaire] (#628) : dans les pastilles, à la place des initiales.
  final List<String> avatarIds;

  @override
  Widget build(BuildContext context) {
    final matchOver = game.matchWinner != null;
    if (matchOver) {
      // Fin de partie (#1729) : gros score, gif, Rejouer / Quitter.
      final me = game.scores[Player.player];
      final them = game.scores[Player.opponent];
      return ColoredBox(
        color: Colors.black54,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: GameEndCard(
              won: game.matchWinner == Player.player,
              score: '$me – $them',
              standings: [
                GameEndStanding(
                  name: 'Toi',
                  score: '$me',
                  winner: game.matchWinner == Player.player,
                ),
                GameEndStanding(
                  name: 'Le voisin',
                  score: '$them',
                  winner: game.matchWinner == Player.opponent,
                ),
              ],
              prefix: 'domino',
              revealed: revealed,
              onReplay: onRestart,
            ),
          ),
        ),
      );
    }
    final title = matchOver
        ? (game.matchWinner == Player.player ? 'Victoire !' : 'Le voisin gagne')
        : (game.roundWinner == Player.player ? 'Bien joué !' : 'On remet ça ?');
    final points = game.pointsAwarded;
    final canContinue = game.roundWinner != null && game.matchWinner == null;
    final stats = DominoRoundStats(game);

    // Motif sous le nom : comment la manche s'est finie et ce qui reste en main.
    String reasonFor(Player p) {
      final parts = <String>[
        if (forfeited && game.matchWinner == p) t('domForfeit'),
        if (stats.endedByDomino && game.roundWinner == p) t('domDomino'),
        if (!forfeited && stats.endedByBlock) t('domBlocked'),
        tf('domTilesLeft', {'n': '${stats.tilesLeft(p)}'}),
      ];
      return parts.join(' · ');
    }

    return ColoredBox(
      color: Colors.black54,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: RoundResultPanel(
            title: title,
            badge: matchOver
                ? Strings.dominoMatchOver.toUpperCase()
                : 'MANCHE ${game.round} TERMINÉE',
            won: matchOver ? game.matchWinner == Player.player : null,
            revealed: revealed,
            rows: [
              RoundResultRow(
                name: t('you'),
                color: RoundResultColors.seat(0),
                avatarId: avatarIds.isNotEmpty ? avatarIds[0] : null,
                value: game.roundWinner == Player.player ? '+$points' : '0',
                total: '${game.scores[Player.player]}',
                highlight: game.roundWinner == Player.player,
              ),
              RoundResultRow(
                name: t('opponent'),
                color: RoundResultColors.seat(1),
                avatarId: avatarIds.length > 1 ? avatarIds[1] : null,
                value: game.roundWinner == Player.opponent ? '+$points' : '0',
                total: '${game.scores[Player.opponent]}',
                highlight: game.roundWinner == Player.opponent,
              ),
            ],
            footer: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (matchOver)
                  DominoEndGif(won: game.matchWinner == Player.player),
                _DominoProgress(
                  stats: stats,
                  target: game.targetScore,
                  statusOf: reasonFor,
                ),
              ],
            ),
            actions: [
              DialogButton(
                label: canContinue ? t('nextRound') : t('replay'),
                onTap: canContinue ? onNext : onRestart,
              ),
              TextButton(
                onPressed: onMenu,
                child: Text(
                  t('backToMenu'),
                  style: const TextStyle(color: ComicPalette.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bilan par joueur : statut de fin, pierres restantes et barre vers l'objectif.
class _DominoProgress extends StatelessWidget {
  const _DominoProgress({
    required this.stats,
    required this.target,
    required this.statusOf,
  });

  final DominoRoundStats stats;
  final int target;
  final String Function(Player) statusOf;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const ValueKey('domino-progress'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          tf('domGoal', {'n': '$target'}),
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: ComicPalette.ink,
            fontWeight: FontWeight.w900,
            fontSize: 11,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 6),
        for (final p in Player.values) _playerBar(p),
      ],
    );
  }

  Widget _playerBar(Player p) {
    final name = p == Player.player ? t('you') : t('opponent');
    const ink11 = TextStyle(
      color: ComicPalette.ink,
      fontSize: 11,
      fontWeight: FontWeight.w700,
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$name · ${statusOf(p)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ink11,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                tf('domToTarget', {'n': '${stats.remaining(p)}'}),
                style: ink11,
              ),
            ],
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: stats.progress(p)),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: v,
                minHeight: 8,
                color: RoundResultColors.seat(p == Player.player ? 0 : 1),
                backgroundColor: ComicPalette.paper,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton « Menu » du Domino en case BD (issue #97).
