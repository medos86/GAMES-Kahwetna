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

/// Pose : la pierre quitte la main (ou la zone adverse) de [player] pour rejoindre la chaîne.
class DominoPlay extends DominoMotion {
  const DominoPlay({
    required super.player,
    required super.tileId,
    required this.tile,
  });

  /// Pierre posée, avec ses deux valeurs, pour la montrer face visible pendant le vol.
  final PlacedTile tile;
}

/// Mouvements de pierres entre deux états consécutifs d'une même manche.
/// Une pioche baisse la pioche de une pierre ; une pose allonge la chaîne de une pierre.
/// Vide si la manche a changé ou si plusieurs changements sont ambigus.
List<DominoMotion> dominoMotions(DominoState prev, DominoState next) {
  if (prev.round != next.round) return const [];
  if (next.boneyard.length == prev.boneyard.length - 1) {
    return _drawMotions(prev, next);
  }
  if (next.boneyard.length == prev.boneyard.length &&
      next.chain.length == prev.chain.length + 1) {
    final play = _playMotion(prev, next);
    return play == null ? const <DominoMotion>[] : <DominoMotion>[play];
  }
  return const [];
}

List<DominoMotion> _drawMotions(DominoState prev, DominoState next) {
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

/// Pose : une seule pierre nouvelle sur la chaîne, retirée de la main d'un joueur.
DominoPlay? _playMotion(DominoState prev, DominoState next) {
  final prevChainIds = {for (final tile in prev.chain) tile.id};
  final placed = [
    for (final tile in next.chain)
      if (!prevChainIds.contains(tile.id)) tile,
  ];
  if (placed.length != 1) return null;
  final tile = placed.single;
  for (final player in Player.values) {
    final before = prev.hands[player] ?? const <DominoTile>[];
    final after = next.hands[player] ?? const <DominoTile>[];
    if (after.length != before.length - 1) continue;
    final wasInHand = before.any((t) => t.id == tile.id);
    final stillInHand = after.any((t) => t.id == tile.id);
    if (wasInHand && !stillInHand) {
      return DominoPlay(player: player, tileId: tile.id, tile: tile);
    }
  }
  return null;
}

/// Pierre en vol face cachée : même dégradé que les dos adverses.
class _FlyingBack extends StatelessWidget {
  const _FlyingBack();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: _backGradient,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: _edge, width: 2),
      ),
    );
  }
}
