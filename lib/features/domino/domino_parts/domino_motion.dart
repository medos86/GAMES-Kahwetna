part of '../domino_screen.dart';

// Mouvements de pierres visibles (#1379 pioche, #1380 pose) : ce qui a changé entre deux états.

/// Mouvement d'une pierre à animer. [tileId] est la pierre concernée.
sealed class DominoMotion {
  const DominoMotion({required this.player, required this.tileId});

  final Player player;
  final String tileId;
}

/// Pioche : la pierre passe de la pioche à la main de [player].
class DominoDraw extends DominoMotion {
  const DominoDraw({required super.player, required super.tileId});
}

/// Mouvements de pioche entre deux états consécutifs d'une même manche.
/// Vide si la manche a changé, si rien n'a été pioché ou si plusieurs changements sont ambigus.
List<DominoMotion> dominoMotions(DominoState prev, DominoState next) {
  if (prev.round != next.round) return const [];
  if (next.boneyard.length != prev.boneyard.length - 1) return const [];
  final motions = <DominoMotion>[];
  for (final player in Player.values) {
    final before = prev.hands[player] ?? const <DominoTile>[];
    final after = next.hands[player] ?? const <DominoTile>[];
    if (after.length != before.length + 1) continue;
    final beforeIds = {for (final tile in before) tile.id};
    for (final tile in after) {
      if (!beforeIds.contains(tile.id)) {
        motions.add(DominoDraw(player: player, tileId: tile.id));
        break;
      }
    }
  }
  return motions;
}

/// Pierre en vol face cachée : même dégradé que les dos adverses.
class _FlyingBack extends StatelessWidget {
  const _FlyingBack();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD94A61), Color(0xFF8F203D)],
        ),
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: _edge, width: 2),
      ),
    );
  }
}
