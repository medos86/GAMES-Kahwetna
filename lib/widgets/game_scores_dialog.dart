import 'package:flutter/material.dart';

import '../core/i18n/app_language.dart';
import '../core/strings.dart';
import 'avatar_view.dart';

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
/// Le panneau descend du haut du tapis (#1085) ; [subtitle] affiche la difficulté choisie.
Future<void> showGameScores(
  BuildContext context, {
  required int target,
  required List<GameScoreRow> rows,
  Widget? subtitle,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  // showGeneralDialog plutôt que showDialog : pas besoin de MaterialLocalizations
  // (absentes dans certains contextes de test, cf. Ludo).
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: Strings.hideScores,
    barrierColor: Colors.black54,
    transitionDuration: reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 320),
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
        backgroundColor: const Color(0xFFFFF8E7),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${Strings.showScores} · $target',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                subtitle,
              ],
              const SizedBox(height: 12),
              for (final row in rows) _ScoreRowTile(row: row),
              IconButton(
                tooltip: Strings.hideScores,
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Libellé d'une manche : « Manche 2 : 5 » (texte traduit, #1085).
String _roundLabel(int index, int points) {
  final name = t('round').replaceAll('{n}', '${index + 1}');
  return '$name : $points';
}

class _ScoreRowTile extends StatelessWidget {
  const _ScoreRowTile({required this.row});

  final GameScoreRow row;

  @override
  Widget build(BuildContext context) {
    final avatarId = row.avatarId;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (avatarId != null) ...[
                AvatarView(
                  avatarId: avatarId,
                  size: 36,
                  semanticLabel: row.label,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  row.label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                '${row.value}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (row.rounds.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < row.rounds.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE16B),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _roundLabel(i, row.rounds[i]),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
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
