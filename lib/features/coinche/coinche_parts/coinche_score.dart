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
                for (final team in [
                  controller.seats.myTeam,
                  controller.seats.theirTeam,
                ])
                  GameScoreRow(
                    label: _teamLabel(team, controller.seats.myTeam),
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
                title: 'Belote',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
