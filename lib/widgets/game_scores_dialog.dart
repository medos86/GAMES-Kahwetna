import 'package:flutter/material.dart';

import '../core/strings.dart';

/// Une ligne du panneau des scores : un joueur (ou une équipe) et son total.
class GameScoreRow {
  const GameScoreRow({required this.label, required this.value});

  final String label;
  final int value;
}

/// Ouvre le panneau des scores au toucher de la coupe (#1084).
/// Version minimale commune aux jeux : le détail manche par manche viendra avec #1085.
Future<void> showGameScores(
  BuildContext context, {
  required int target,
  required List<GameScoreRow> rows,
}) {
  // showGeneralDialog plutôt que showDialog : pas besoin de MaterialLocalizations
  // (absentes dans certains contextes de test, cf. Ludo).
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: Strings.hideScores,
    barrierColor: Colors.black54,
    pageBuilder: (dialogContext, _, __) => Dialog(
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
            const SizedBox(height: 12),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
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
              ),
            IconButton(
              tooltip: Strings.hideScores,
              onPressed: () => Navigator.of(dialogContext).pop(),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    ),
  );
}
