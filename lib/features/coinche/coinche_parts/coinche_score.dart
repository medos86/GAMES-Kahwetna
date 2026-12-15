part of '../coinche_screen.dart';

class _Header extends StatelessWidget {
  const _Header({required this.controller, required this.difficulty});

  final CoincheController controller;
  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) {
    return GameHeader(
      onMenu: () => Navigator.of(context).maybePop(),
      center: Expanded(
        child: Center(
          child: Text(
            'Manche ${controller.match.round}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Bouclier du taux de l'annonce en cours, à côté de la coupe (#1186).
          _contractShield(controller),
          const SizedBox(width: RamiMinOpeningShield.trailingGap),
          TrophyBadge(
            target: controller.match.target,
            size: 48,
            tint: difficultyTint(difficulty),
            onTap: () => showGameScores(
              context,
              target: controller.match.target,
              difficulty: difficulty,
              feltDecoration: BoxDecoration(gradient: coincheFeltGradient()),
              rows: [
                for (final team in Team.values)
                  GameScoreRow(
                    label: _teamLabel[team]!,
                    value: controller.match.scores[team]!,
                    rounds: [
                      for (final r in controller.match.roundHistory)
                        r[team] ?? 0,
                    ],
                  ),
              ],
              onStats: () => openGameStats(
                context,
                game: 'coinche',
                title: 'Coinche',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouclier du taux de l'annonce : vide (place réservée) tant qu'aucune annonce n'est posée (#1186).
Widget _contractShield(CoincheController controller) {
  final contract = controller.round.contract;
  if (contract == null) {
    return const SizedBox(width: CoincheContractSuitShield.width);
  }
  return CoincheContractSuitShield(
    key: const Key('coincheContractShield'),
    value: contract.value,
    mode: contract.mode,
    label: 'Taux de l\'annonce : ${contract.value}',
  );
}
