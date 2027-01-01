import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';
import '../../game/coinche.dart';
import '../../widgets/frame_gauge.dart';

/// Cadre du plateau transformé en jauge : moitié gauche « Nous », moitié droite
/// « Eux », remplies du bas vers le haut ; en haut, l'objectif est atteint.
class CoincheFrameGauge extends StatelessWidget {
  const CoincheFrameGauge({super.key, required this.round, this.us = Team.ns});

  final RoundState round;

  /// Équipe du joueur local : la moitié gauche (#2360).
  final Team us;

  @override
  Widget build(BuildContext context) {
    final progress = roundProgress(round);
    if (progress == null) return const SizedBox.shrink();
    double ratio(Team team) {
      final p = progress[team]!;
      return p.goal <= 0 ? 1 : (p.points / p.goal).clamp(0.0, 1.0);
    }

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final team in Team.values)
            FrameGaugeSide(
              paintKey: ValueKey('gauge:${team.name}'),
              ratio: ratio(team),
              left: team == us,
              color: team == us ? ToastPalette.success : ComicPalette.red,
            ),
        ],
      ),
    );
  }
}
