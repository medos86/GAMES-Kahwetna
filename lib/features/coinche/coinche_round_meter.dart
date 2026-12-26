import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/coinche.dart';

/// Jauge de la manche (#2223) : points ramassés et objectif de chaque équipe.
/// Masquée tant que le jeu de la carte n'a pas commencé.
class CoincheRoundMeter extends StatelessWidget {
  const CoincheRoundMeter({super.key, required this.round});

  final RoundState round;

  @override
  Widget build(BuildContext context) {
    final progress = roundProgress(round);
    if (progress == null) return const SizedBox.shrink();
    final attackReached = progress.values.any((p) => p.attack && p.reached);
    final contractSet = progress.values.any((p) => !p.attack && p.reached);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          for (final team in Team.values) ...[
            if (team != Team.values.first) const SizedBox(width: 8),
            Expanded(
              child: _TeamMeter(
                key: ValueKey('meter:${team.name}'),
                team: team,
                progress: progress[team]!,
                attackReached: attackReached,
                contractSet: contractSet,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Texte d'état sous la jauge d'une équipe.
String coincheMeterStatus(
  TeamProgress p, {
  required bool attackReached,
  required bool contractSet,
}) {
  if (p.attack) {
    if (p.reached) return t('coincheMeterReached');
    if (contractSet) return t('coincheFailed');
    return tf('coincheMeterLeft', {'n': '${p.remaining}'});
  }
  if (p.reached) return t('coincheMeterSetDone');
  if (attackReached) return t('coincheMade');
  // Objectif atteint mais une belote cachée peut encore sauver le contrat.
  if (p.remaining == 0) return t('coincheMeterSetUnlessBelote');
  return tf('coincheMeterToSet', {'n': '${p.remaining}'});
}

class _TeamMeter extends StatelessWidget {
  const _TeamMeter({
    super.key,
    required this.team,
    required this.progress,
    required this.attackReached,
    required this.contractSet,
  });

  final Team team;
  final TeamProgress progress;
  final bool attackReached;
  final bool contractSet;

  @override
  Widget build(BuildContext context) {
    final color = team == Team.ns ? ComicPalette.seatGreen : ComicPalette.red;
    final ratio = progress.goal <= 0
        ? 1.0
        : (progress.points / progress.goal).clamp(0, 1);
    final status = coincheMeterStatus(
      progress,
      attackReached: attackReached,
      contractSet: contractSet,
    );
    final name = t(team == Team.ns ? 'coincheUs' : 'coincheThem');
    const ink = ComicPalette.ink;

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$name : ${progress.points} / ${progress.goal}. $status',
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        decoration: BoxDecoration(
          color: progress.reached
              ? const Color(0xFFFFE16B)
              : const Color(0xFFFFF8E7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ink, width: 3),
          boxShadow: const [BoxShadow(color: ink, offset: Offset(0, 4))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // Icône : cible pour le preneur, bouclier pour la défense.
                Icon(
                  progress.attack ? Icons.track_changes : Icons.shield,
                  size: 16,
                  color: color,
                ),
                const SizedBox(width: 3),
                Expanded(
                  child: Text(
                    progress.bonus > 0 && !progress.attack
                        ? '$name +${progress.bonus}'
                        : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                    ),
                  ),
                ),
                // Le score rétrécit plutôt que de déborder sur petit écran.
                Flexible(
                  flex: 2,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${progress.points} / ${progress.goal}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Container(
              height: 10,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: ink, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: ratio.toDouble()),
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutBack,
                builder: (context, value, _) => FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: value.clamp(0.0, 1.0),
                  child: ColoredBox(color: color),
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                status,
                maxLines: 1,
                style: const TextStyle(
                  color: ink,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
