part of '../chkobba_screen.dart';

String _roundsLabel(int rounds) {
  if (rounds > 1) return tf('chkRoundMany', {'n': '$rounds'});
  return tf('chkRoundOne', {'n': '$rounds'});
}

/// Résultat final de la partie (affiché sur le tapis après le récapitulatif).
class _FinalCard extends StatelessWidget {
  const _FinalCard({required this.state});

  final ChkobbaState state;

  @override
  Widget build(BuildContext context) {
    final won = state.winner == Player.player;
    final rounds = state.round;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black, width: 3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ChkobbaEndGif(won: won),
          const SizedBox(height: 8),
          Text(
            won ? t('chkFinalWin') : t('chkFinalLose'),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 26,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${state.scores[Player.player]} – ${state.scores[Player.opponent]} · ${_roundsLabel(rounds)}',
            style: const TextStyle(
              color: Colors.white70,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// Catégorie de fin de manche : clé de libellé, pictogramme, correspondance.
typedef _ChkCategory = ({
  String key,
  String icon,
  bool Function(String) matches,
});

/// Récapitulatif de manche Chkobba en style BD, via [ResultDialog] (issue #295).
/// Tableau (issue #1304) : une ligne par catégorie avec son icône, les points de
/// chaque joueur, puis le total de la manche et le score cumulé.
class ChkobbaRoundCard extends StatelessWidget {
  const ChkobbaRoundCard({
    super.key,
    required this.summary,
    required this.onContinue,
    this.avatarIds = const [],
    this.revealed,
    this.onReplay,
    this.continueLabel,
    this.youName,
    this.oppName,
  });

  final ChkobbaRoundScore summary;

  /// Pseudos réels (en ligne). Null : libellés « Vous / Adversaire ».
  final String? youName;
  final String? oppName;
  final VoidCallback onContinue;

  /// Issue #1729 : fin de partie, « Rejouer » (repli : [onContinue]).
  final VoidCallback? onReplay;

  /// Libellé du bouton de fin de manche (en ligne : « OK (n) », #1845). Null : libellé par défaut.
  final String? continueLabel;

  /// Issue #932 : animation de fin montée après la pub.
  final ValueListenable<bool>? revealed;

  /// Avatars [joueur, adversaire] (#628) : dans l'en-tête du tableau.
  final List<String> avatarIds;

  String? _avatarAt(int index) =>
      index < avatarIds.length ? avatarIds[index] : null;

  // La correspondance porte sur le libellé français produit par la logique du jeu (inchangé).
  // Seul l'affichage est traduit, avec une clé lue à chaque build (pas de cache de langue).
  static final List<_ChkCategory> _categories = [
    (
      key: 'catChkobba',
      icon: '🎯',
      matches: (l) => l.startsWith('Chkobba'),
    ),
    (
      key: 'catHaya',
      icon: '7♦',
      matches: (l) => l.startsWith('Haya'),
    ),
    (
      key: 'catCards',
      icon: '🃏',
      matches: (l) => l == 'Cartes',
    ),
    (
      key: 'catDeniers',
      icon: '♦',
      matches: (l) => l == 'Deniers',
    ),
    (
      key: 'catBermila',
      icon: '7',
      matches: (l) => l == 'Bermila',
    ),
  ];

  int _pointsFor(Player p, bool Function(String) matches) => summary.points[p]!
      .where((x) => matches(x.label))
      .fold(0, (sum, x) => sum + x.value);

  int _total(Player p) => summary.points[p]!.fold(0, (sum, x) => sum + x.value);

  /// Une ligne par joueur, même format que les autres jeux (issue #526).
  @override
  Widget build(BuildContext context) {
    final state = summary.state;
    final hasWinner = state.winner != null;
    final roundYou = _total(Player.player);
    final roundOpp = _total(Player.opponent);
    if (hasWinner) {
      // Fin de partie (#1729) : gros score, gif, Rejouer / Quitter.
      final me = state.scores[Player.player];
      final them = state.scores[Player.opponent];
      return GameEndCard(
        won: state.winner == Player.player,
        score: '$me – $them',
        subtitle: _roundsLabel(state.round),
        standings: [
          GameEndStanding(
            name: youName ?? t('you'),
            score: '$me',
            winner: state.winner == Player.player,
          ),
          GameEndStanding(
            name: oppName ?? t('opponent'),
            score: '$them',
            winner: state.winner == Player.opponent,
          ),
        ],
        prefix: 'chkobba',
        revealed: revealed,
        onReplay: onReplay ?? onContinue,
      );
    }
    return RoundResultPanel(
      title: tf('chkRoundTitle', {'n': '${state.round}'}),
      badge: tf('chkTargetBadge', {'n': '${state.targetScore}'}),
      won: hasWinner ? state.winner == Player.player : null,
      revealed: revealed,
      rows: const [],
      body: _ScoreTable(
        categories: _categories,
        youName: youName ?? t('you'),
        oppName: oppName ?? t('opponent'),
        youAvatar: _avatarAt(0),
        oppAvatar: _avatarAt(1),
        youPoints: (c) => _pointsFor(Player.player, c.matches),
        oppPoints: (c) => _pointsFor(Player.opponent, c.matches),
        roundYou: roundYou,
        roundOpp: roundOpp,
        scoreYou: state.scores[Player.player]!,
        scoreOpp: state.scores[Player.opponent]!,
      ),
      actions: [
        _ComicButton(
          label: hasWinner
              ? t('chkSeeFinal')
              : (continueLabel ?? t('chkNextRound')),
          onTap: onContinue,
        ),
      ],
    );
  }
}

/// Tableau de fin de manche : catégories × joueurs, avec totaux (issue #1304).
class _ScoreTable extends StatelessWidget {
  const _ScoreTable({
    required this.categories,
    required this.youName,
    required this.oppName,
    required this.youAvatar,
    required this.oppAvatar,
    required this.youPoints,
    required this.oppPoints,
    required this.roundYou,
    required this.roundOpp,
    required this.scoreYou,
    required this.scoreOpp,
  });

  final List<_ChkCategory> categories;
  final String youName;
  final String oppName;
  final String? youAvatar;
  final String? oppAvatar;
  final int Function(_ChkCategory) youPoints;
  final int Function(_ChkCategory) oppPoints;
  final int roundYou;
  final int roundOpp;
  final int scoreYou;
  final int scoreOpp;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[
      _Row(
        left: _Head(text: t('roundCategory')),
        you: _PlayerHead(
          name: youName,
          color: RoundResultColors.seat(0),
          avatarId: youAvatar,
        ),
        opp: _PlayerHead(
          name: oppName,
          color: RoundResultColors.seat(1),
          avatarId: oppAvatar,
        ),
      ),
      for (final c in categories)
        _Row(
          left: _CategoryCell(icon: c.icon, label: t(c.key)),
          you: _PointsCell(
            value: youPoints(c),
            win: youPoints(c) > oppPoints(c),
          ),
          opp: _PointsCell(
            value: oppPoints(c),
            win: oppPoints(c) > youPoints(c),
          ),
        ),
      _Row(
        left: _Head(text: t('roundTotal')),
        you: _PointsCell(
          value: roundYou,
          win: roundYou > roundOpp,
          bold: true,
        ),
        opp: _PointsCell(
          value: roundOpp,
          win: roundOpp > roundYou,
          bold: true,
        ),
      ),
      _Row(
        left: _Head(text: t('seatInfoScore')),
        you: _TotalCell(value: scoreYou),
        opp: _TotalCell(value: scoreOpp),
      ),
    ];
    return Container(
      decoration: BoxDecoration(
        color: ComicPalette.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ComicPalette.ink, width: 3),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: rows),
    );
  }
}

/// Une ligne du tableau : catégorie puis une colonne par joueur.
class _Row extends StatelessWidget {
  const _Row({
    required this.left,
    required this.you,
    required this.opp,
  });

  final Widget left;
  final Widget you;
  final Widget opp;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: ComicPalette.ink, width: 1.5)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: left,
              ),
            ),
            SizedBox(width: 66, child: you),
            SizedBox(width: 66, child: opp),
          ],
        ),
      ),
    );
  }
}

/// Libellé d'en-tête (colonne catégorie).
class _Head extends StatelessWidget {
  const _Head({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: ComicPalette.ink,
        fontWeight: FontWeight.w900,
        fontSize: 13,
      ),
    );
  }
}

/// En-tête d'un joueur : pastille (avatar ou initiale) puis nom.
class _PlayerHead extends StatelessWidget {
  const _PlayerHead({
    required this.name,
    required this.color,
    required this.avatarId,
  });

  final String name;
  final Color color;
  final String? avatarId;

  @override
  Widget build(BuildContext context) {
    final avatar = avatarId;
    final initial = name.isEmpty ? '' : name.substring(0, 1).toUpperCase();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: ComicPalette.ink, width: 2),
            ),
            child: avatar != null
                ? ClipOval(
                    child: AvatarView(
                      avatarId: avatar,
                      state: AvatarState.neutral,
                      size: 24,
                      isActive: false,
                      semanticLabel: name,
                    ),
                  )
                : Text(
                    initial,
                    style: TextStyle(
                      color: RoundResultColors.textOn(color),
                      fontFamily: 'Bangers',
                      fontSize: 15,
                    ),
                  ),
          ),
          const SizedBox(height: 2),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ComicPalette.ink,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// Catégorie : pictogramme (7♦, 🃏, ♦, 7, 🎯) puis libellé.
class _CategoryCell extends StatelessWidget {
  const _CategoryCell({required this.icon, required this.label});

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final isSuit = icon == '♦';
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ComicPalette.paper,
            shape: BoxShape.circle,
            border: Border.all(color: ComicPalette.ink, width: 2),
          ),
          child: Text(
            icon,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              color: isSuit ? ComicPalette.red : ComicPalette.ink,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ComicPalette.ink,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

/// Points d'une catégorie pour un joueur ; gagnant en or ; « – » si rien.
class _PointsCell extends StatelessWidget {
  const _PointsCell({
    required this.value,
    required this.win,
    this.bold = false,
  });

  final int value;
  final bool win;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      color: win ? ComicPalette.gold : null,
      child: Text(
        value == 0 ? '–' : '+$value',
        style: TextStyle(
          color: ComicPalette.ink,
          fontWeight: bold || value != 0 ? FontWeight.w900 : FontWeight.w600,
          fontSize: 15,
        ),
      ),
    );
  }
}

/// Score cumulé de la partie, en bas du tableau.
class _TotalCell extends StatelessWidget {
  const _TotalCell({required this.value});

  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      child: Text(
        '$value',
        style: const TextStyle(
          color: ComicPalette.ink,
          fontWeight: FontWeight.w900,
          fontSize: 18,
        ),
      ),
    );
  }
}

/// Bouton d'action en style BD : fond or, contour encre, ombre portée.
class _ComicButton extends StatelessWidget {
  const _ComicButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ComicPalette.gold,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ComicPalette.ink, width: 3),
            boxShadow: const [
              BoxShadow(color: ComicPalette.ink, offset: Offset(0, 5)),
            ],
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 16,
              color: ComicPalette.ink,
            ),
          ),
        ),
      ),
    );
  }
}

/// Feuille de choix quand une carte peut prendre plusieurs combinaisons (« Que veux-tu prendre ? »).
class _CapturePicker extends StatelessWidget {
  const _CapturePicker({required this.options});

  final List<List<ChkobbaCard>> options;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ScobaPalette.felt,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Colors.black, width: 4)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t('chkPickCapture'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: ScobaPalette.ink,
                  fontWeight: FontWeight.w900,
                  fontSize: 20,
                ),
              ),
              const SizedBox(height: 12),
              for (final option in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(option),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.black, width: 3),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (final card in option)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: SizedBox(
                                width: 52,
                                height: 74,
                                child: ChkobbaCardFace(card: card),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: ScobaPalette.ink,
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(Strings.actCancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
