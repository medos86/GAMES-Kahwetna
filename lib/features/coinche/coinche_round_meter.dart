import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/coinche.dart';
import 'coinche_score_pop.dart';
import 'coinche_seats.dart';

/// Score de manche (#2223) posé dans les deux coins hauts du plateau : points
/// ramassés et objectif de chaque équipe. Masqué tant que le jeu n'a pas
/// commencé ; le remplissage est dessiné par le cadre du plateau.
class CoincheRoundMeter extends StatelessWidget {
  const CoincheRoundMeter({super.key, required this.round, this.us = Team.ns});

  final RoundState round;

  /// Équipe du joueur local : « Nous », à gauche (#2360).
  final Team us;

  @override
  Widget build(BuildContext context) {
    final progress = roundProgress(round);
    if (progress == null) return const SizedBox.shrink();
    final attackReached = progress.values.any((p) => p.attack && p.reached);
    final contractSet = progress.values.any((p) => !p.attack && p.reached);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(112.0, constraints.maxWidth * 0.31);
        return Row(
          textDirection: TextDirection.ltr,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final team in [us, coincheOtherTeam(us)])
              SizedBox(
                width: width,
                child: _ScorePlaque(
                  key: ValueKey('meter:${team.name}'),
                  team: team,
                  ours: team == us,
                  progress: progress[team]!,
                  attackReached: attackReached,
                  contractSet: contractSet,
                ),
              ),
          ],
        );
      },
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

/// Plaque BD inclinée : bandeau d'équipe, gros score, état.
class _ScorePlaque extends StatelessWidget {
  const _ScorePlaque({
    super.key,
    required this.ours,
    required this.progress,
    required this.attackReached,
    required this.contractSet,
  });

  final bool ours;
  final TeamProgress progress;
  final bool attackReached;
  final bool contractSet;

  @override
  Widget build(BuildContext context) {
    final color = ours ? ComicPalette.seatGreen : ComicPalette.red;
    final status = coincheMeterStatus(
      progress,
      attackReached: attackReached,
      contractSet: contractSet,
    );
    final name = t(ours ? 'coincheUs' : 'coincheThem');
    const ink = ComicPalette.ink;
    final still = MediaQuery.disableAnimationsOf(context);

    final card = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: progress.reached ? ComicPalette.gold : ComicPalette.paper,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ink, width: 3),
        boxShadow: const [BoxShadow(color: ink, offset: Offset(3, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ColoredBox(
            color: color,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Cible pour le preneur, bouclier pour la défense.
                Icon(
                  progress.attack ? Icons.track_changes : Icons.shield,
                  size: 13,
                  color: ComicPalette.white,
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    progress.bonus > 0 && !progress.attack
                        ? '$name +${progress.bonus}'
                        : name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Bangers',
                      color: ComicPalette.white,
                      fontSize: 14,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text.rich(
                    TextSpan(
                      text: '${progress.points}',
                      style: const TextStyle(fontSize: 26),
                      children: [
                        TextSpan(
                          text: ' / ${progress.goal}',
                          style: const TextStyle(fontSize: 15),
                        ),
                      ],
                    ),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(fontFamily: 'Bangers', color: ink),
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    status,
                    maxLines: 1,
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$name : ${progress.points} / ${progress.goal}. $status',
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Transform.rotate(
            angle: ours ? -0.05 : 0.05,
            // Coup de tampon quand l'objectif est atteint.
            child: TweenAnimationBuilder<double>(
              key: ValueKey(progress.reached),
              tween: Tween(begin: progress.reached ? 1.3 : 1, end: 1),
              duration:
                  still ? Duration.zero : const Duration(milliseconds: 450),
              curve: Curves.easeOutBack,
              builder: (context, scale, child) =>
                  Transform.scale(scale: scale, child: child),
              child: card,
            ),
          ),
          Positioned(
            bottom: -26,
            child: CoincheScorePop(points: progress.points),
          ),
        ],
      ),
    );
  }
}
