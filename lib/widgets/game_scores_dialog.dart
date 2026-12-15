import 'package:flutter/material.dart';

import '../core/i18n/app_language.dart';
import '../core/menu/menu_models.dart';
import '../core/strings.dart';
import '../core/theme/comic_palette.dart';
import '../core/theme/scoba_palette.dart';
import 'avatar_view.dart';
import 'difficulty_chip.dart';

/// Une ligne du panneau des scores : un joueur (ou une équipe), son avatar, son total
/// et, quand le jeu les garde, ses points manche par manche (#1085).
class GameScoreRow {
  const GameScoreRow({
    required this.label,
    required this.value,
    this.avatarId,
    this.rounds = const [],
  });

  final String label;
  final int value;

  /// Avatar du joueur (identifiant de `avatar_catalog`). Absent : pas d'avatar affiché.
  final String? avatarId;

  /// Points de chaque manche terminée, dans l'ordre. Vide : pas de détail affiché.
  final List<int> rounds;
}

/// Ouvre le panneau des scores au toucher de la coupe (#1084).
/// [feltDecoration] : décor du tapis du jeu courant (#1778), [textColor] : encre lisible sur ce décor.
/// Le panneau descend du haut du tapis (#1085) et reprend le cadre et les arrondis
/// du tapis de jeu (#1086) ; [subtitle] affiche la difficulté choisie.
Future<void> showGameScores(
  BuildContext context, {
  required int target,
  required List<GameScoreRow> rows,
  Widget? subtitle,
  Difficulty? difficulty,
  BoxDecoration? feltDecoration,
  VoidCallback? onStats,
  Color textColor = ComicPalette.white,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  // showGeneralDialog plutôt que showDialog : pas besoin de MaterialLocalizations
  // (absentes dans certains contextes de test, cf. Ludo).
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: Strings.hideScores,
    barrierColor: Colors.black54,
    transitionDuration:
        reduceMotion ? Duration.zero : const Duration(milliseconds: 320),
    transitionBuilder: (_, animation, __, child) => SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, -1),
        end: Offset.zero,
      ).animate(animation),
      child: child,
    ),
    pageBuilder: (dialogContext, _, __) => SafeArea(
      child: Dialog(
        alignment: Alignment.topCenter,
        insetPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          key: const ValueKey('scores-felt'),
          // Même recette que le tapis de jeu : cadre bois, tapis aux coins arrondis.
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: ComicPalette.tableWood,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.black, width: 3),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: DecoratedBox(
              decoration: feltDecoration ?? ScobaPalette.tapisPremiumDecoration,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${Strings.showScores} · $target',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: textColor,
                      ),
                    ),
                    if (difficulty != null) ...[
                      DifficultyChip(difficulty: difficulty),
                      const SizedBox(height: 6),
                    ],
                    if (subtitle != null) ...[
                      const SizedBox(height: 6),
                      subtitle,
                    ],
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final row in rows)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: ScoreRowTile(
                                row: row,
                                leader: _isLeader(rows, row),
                              ),
                            ),
                          ),
                      ],
                    ),
                    if (onStats != null)
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(dialogContext).pop();
                          onStats();
                        },
                        icon: Icon(
                          Icons.bar_chart,
                          color: textColor,
                        ),
                        label: Text(
                          'Statistiques',
                          style: TextStyle(color: textColor),
                        ),
                      ),
                    IconButton(
                      tooltip: Strings.hideScores,
                      onPressed: () => Navigator.of(dialogContext).pop(),
                      icon: Icon(Icons.close, color: textColor),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Libellé d'une manche (texte traduit, #1085) : « Manche 2 ».
String _roundName(int index) => t('round').replaceAll('{n}', '${index + 1}');

/// Une ligne par manche : nom à gauche, points à droite, même présentation pour tous les jeux (#1776).
class _RoundLine extends StatelessWidget {
  const _RoundLine({required this.index, required this.points});

  final int index;
  final int points;

  @override
  Widget build(BuildContext context) {
    final name = _roundName(index);
    return Semantics(
      label: '$name : $points',
      child: ExcludeSemantics(
        child: Container(
          key: ValueKey('round-line-$index'),
          padding: const EdgeInsets.symmetric(vertical: 2),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: ComicPalette.ink, width: 1)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: ComicPalette.ink,
                  ),
                ),
              ),
              Text(
                '$points',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: ComicPalette.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Seul joueur en tête (score le plus haut, sans égalité) : sa puce passe en or, comme le joueur actif de Rami (#1700).
bool _isLeader(List<GameScoreRow> rows, GameScoreRow row) {
  var best = row.value;
  var count = 0;
  for (final r in rows) {
    if (r.value > best) best = r.value;
  }
  for (final r in rows) {
    if (r.value == best) count++;
  }
  return row.value == best && count == 1;
}

/// Puce d'un joueur du panneau commun : avatar, nom, total et une ligne par manche (#1779).
class ScoreRowTile extends StatelessWidget {
  const ScoreRowTile({required this.row, this.leader = false});

  final GameScoreRow row;
  final bool leader;

  @override
  Widget build(BuildContext context) {
    final avatarId = row.avatarId;
    return Semantics(
      label: '${row.label} : ${row.value}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: leader ? ComicPalette.gold : ComicPalette.paper,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ComicPalette.ink, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (avatarId != null)
              AvatarView(
                avatarId: avatarId,
                size: 26,
                semanticLabel: row.label,
              ),
            Text(
              row.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w900,
                color: ComicPalette.ink,
              ),
            ),
            Text(
              '${row.value}',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: ComicPalette.ink,
              ),
            ),
            if (row.rounds.isNotEmpty) const SizedBox(height: 4),
            for (var i = 0; i < row.rounds.length; i++)
              _RoundLine(index: i, points: row.rounds[i]),
          ],
        ),
      ),
    );
  }
}
