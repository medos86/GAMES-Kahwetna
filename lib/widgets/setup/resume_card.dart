import 'package:material_ui/material_ui.dart';

import '../../core/menu/save_summary.dart';
import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/theme/game_style.dart';
import '../comic_button.dart';

/// Carte « Partie en cours » : score, objectif, niveau et bouton Reprendre (#2206).
class ResumeCard extends StatelessWidget {
  const ResumeCard({
    super.key,
    required this.summary,
    required this.levelLabel,
    required this.onResume,
  });

  final SaveSummary summary;
  final String levelLabel;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final target = summary.target;
    final details = [
      if (target != null) Strings.sMatchTarget.replaceAll('{n}', '$target'),
      levelLabel,
    ].join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: GameStyle.current.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: ComicPalette.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: ComicPalette.ink, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            Strings.resumeTitle.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Bangers',
              fontSize: 22,
              letterSpacing: 1.2,
              color: ComicPalette.ink,
            ),
          ),
          if (summary.hasScore) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _score(
                    Strings.you,
                    summary.myScore!,
                    const Color(0xFF047857),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _score(
                    Strings.opponent,
                    summary.opponentScore!,
                    const Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(
            details,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: ComicPalette.ink,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ComicButton(
              label: Strings.resumeContinue,
              icon: Icons.play_arrow,
              variant: ComicButtonVariant.success,
              onPressed: onResume,
            ),
          ),
        ],
      ),
    );
  }

  Widget _score(String name, int score, Color color) => Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: ComicPalette.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color, width: 3),
        ),
        child: Column(
          children: [
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            Text(
              '$score',
              style: TextStyle(
                fontFamily: 'Bangers',
                fontSize: 32,
                color: color,
              ),
            ),
          ],
        ),
      );
}
