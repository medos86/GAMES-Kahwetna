import 'package:flutter/material.dart';

import '../../core/theme/comic_palette.dart';
import '../../widgets/avatar_view.dart';

/// Un joueur du tableau des scores Rami (#2219) : une colonne, son total et ses points par manche.
class RamiScoreColumn {
  const RamiScoreColumn({
    required this.label,
    required this.total,
    required this.rounds,
    this.avatarId,
    this.leader = false,
  });

  final String label;
  final int total;

  /// Points de chaque manche terminée, dans l'ordre.
  final List<int> rounds;
  final String? avatarId;

  /// Seul joueur en tête (le total le plus bas gagne au Rami) : colonne mise en or.
  final bool leader;
}

/// Tableau des scores Rami (#2219) : une colonne par joueur, une ligne par manche.
///
/// Remplace les puces étroites du panneau commun, dont les libellés « Manche n »
/// étaient tronqués. Ici le numéro de manche tient dans une colonne fixe à gauche,
/// chaque joueur a toute la largeur restante et ses points sont centrés et lisibles.
class RamiScoreTable extends StatelessWidget {
  const RamiScoreTable({
    super.key,
    required this.columns,
    this.onTapColumn,
    this.maxBodyHeight,
  });

  final List<RamiScoreColumn> columns;

  /// Toucher l'en-tête d'un joueur (index de colonne) : ouvre sa fiche.
  final ValueChanged<int>? onTapColumn;

  /// Hauteur max de la zone des manches, au-delà elle défile.
  final double? maxBodyHeight;

  static const double _roundColWidth = 26;
  static const double _rowHeight = 24;

  @override
  Widget build(BuildContext context) {
    final rounds = columns.fold<int>(
      0,
      (max, c) => c.rounds.length > max ? c.rounds.length : max,
    );
    final body = Column(
      children: [
        for (var i = 0; i < rounds; i++)
          SizedBox(
            height: _rowHeight,
            child: Row(
              children: [
                SizedBox(
                  width: _roundColWidth,
                  child: Text(
                    '${i + 1}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: ComicPalette.ink,
                    ),
                  ),
                ),
                for (final c in columns)
                  Expanded(
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.leader
                            ? ComicPalette.gold.withValues(alpha: 0.35)
                            : null,
                        border: const Border(
                          top: BorderSide(color: ComicPalette.ink, width: 1),
                        ),
                      ),
                      child: Text(
                        i < c.rounds.length ? '${c.rounds[i]}' : '–',
                        maxLines: 1,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: ComicPalette.ink,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(width: _roundColWidth),
            for (var i = 0; i < columns.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _ScoreHeader(
                    column: columns[i],
                    onTap: onTapColumn == null ? null : () => onTapColumn!(i),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (rounds > 0)
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: maxBodyHeight ?? double.infinity,
            ),
            child: SingleChildScrollView(child: body),
          ),
      ],
    );
  }
}

/// En-tête d'un joueur : avatar, nom court, total en grand.
class _ScoreHeader extends StatelessWidget {
  const _ScoreHeader({required this.column, this.onTap});

  final RamiScoreColumn column;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final avatarId = column.avatarId;
    return Semantics(
      button: onTap != null,
      label: '${column.label} : ${column.total}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          decoration: BoxDecoration(
            color: column.leader ? ComicPalette.gold : ComicPalette.paper,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: ComicPalette.ink, width: 2),
          ),
          child: ExcludeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (avatarId != null)
                  AvatarView(
                    avatarId: avatarId,
                    size: 24,
                    semanticLabel: column.label,
                  ),
                Text(
                  column.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: ComicPalette.ink,
                  ),
                ),
                Text(
                  '${column.total}',
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: ComicPalette.ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
