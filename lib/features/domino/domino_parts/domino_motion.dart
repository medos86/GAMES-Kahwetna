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

/// Pose : la pierre passe de la main de [player] à la chaîne.
class DominoPlace extends DominoMotion {
  const DominoPlace({
    required super.player,
    required super.tileId,
    required this.tile,
  });

  /// Pierre telle qu'elle est posée dans la chaîne (moitiés dans l'ordre de la chaîne).
  final PlacedTile tile;
}

/// Mouvements entre deux états consécutifs d'une même manche (pioches et poses).
/// Vide si la manche a changé ou si rien n'a bougé.
List<DominoMotion> dominoMotions(DominoState prev, DominoState next) {
  if (prev.round != next.round) return const [];
  return [..._drawMotions(prev, next), ..._placeMotions(prev, next)];
}

/// Une seule pierre pioche à la fois : la pioche retire la première pierre de la pioche.
List<DominoMotion> _drawMotions(DominoState prev, DominoState next) {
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

/// Une pierre de plus dans la chaîne : c'est la pierre prise dans la main de son joueur.
List<DominoMotion> _placeMotions(DominoState prev, DominoState next) {
  if (next.chain.length != prev.chain.length + 1) return const [];
  final before = {for (final tile in prev.chain) tile.id};
  for (final placed in next.chain) {
    if (before.contains(placed.id)) continue;
    for (final player in Player.values) {
      final hand = prev.hands[player] ?? const <DominoTile>[];
      if (hand.any((tile) => tile.id == placed.id)) {
        return [DominoPlace(player: player, tileId: placed.id, tile: placed)];
      }
    }
    return const [];
  }
  return const [];
}

/// Quart de tour d'une pierre posée, en radians (sens horaire positif, comme Flutter).
/// Une pierre debout en main, posée à plat, tourne de 90° : sa moitié de tête doit finir
/// à gauche sur une case de gauche de la chaîne (-90°) ou à droite à l'autre bout (+90°).
/// Une case debout garde la pierre debout : aucun tour.
double dominoPlaceTurn({required bool flatTarget, required bool onLeft}) {
  if (!flatTarget) return 0;
  return onLeft ? math.pi / 2 : -math.pi / 2;
}

/// Échelle finale d'une pierre en vol pour qu'elle tienne dans [to] une fois tournée de [turned].
/// Échelle uniforme : la pierre garde ses proportions, elle n'est jamais étirée.
double dominoFlightEndScale({
  required Size from,
  required Rect to,
  required bool turned,
}) {
  final w = turned ? from.height : from.width;
  final h = turned ? from.width : from.height;
  if (w <= 0 || h <= 0) return 1;
  return math.min(to.width / w, to.height / h);
}

/// Cadre d'une pierre en vol à la progression [t] (0 à 1), centré sur le rect du moment.
/// La taille native ([fromSize]) grandit ou rétrécit d'une échelle uniforme vers [endScale],
/// et la pierre tourne de [turn] × t. [face] reçoit la taille native du moment.
Widget dominoFlightFrame({
  required Size fromSize,
  required double t,
  required double endScale,
  required double turn,
  required Widget Function(Size size) face,
}) {
  final scale = 1 + (endScale - 1) * t;
  final size = Size(fromSize.width * scale, fromSize.height * scale);
  return Center(
    child: OverflowBox(
      maxWidth: double.infinity,
      maxHeight: double.infinity,
      child: Transform.rotate(
        angle: turn * t,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: face(size),
        ),
      ),
    ),
  );
}

/// Nombre de pierres adverses à afficher : les dos en vol (clé « opp:… » dans [landing])
/// ne sont pas encore arrivés, donc ils ne comptent pas dans la main adverse.
int dominoOpponentShownCount(int count, Set<String> landing) {
  final flying =
      landing.where((id) => id.startsWith(dominoOpponentLandingPrefix)).length;
  return math.max(0, count - flying);
}

/// Préfixe des identifiants de vol d'une pierre adverse piochée.
const dominoOpponentLandingPrefix = 'opp:';

/// Rect d'une pierre adverse en vol : une pierre centrée dans la zone adverse.
/// La zone entière (bande avec le score) n'est pas une pierre : la pierre y serait étirée.
/// [tileRect] (la pioche, de la taille d'une pierre) donne la taille ; à défaut, une
/// proportion de la hauteur de la zone.
Rect dominoOpponentFlightRect(Rect zone, Rect? tileRect) {
  final width = tileRect?.width ?? zone.height * 0.6;
  final height = tileRect?.height ?? zone.height * 0.9;
  return Rect.fromCenter(center: zone.center, width: width, height: height);
}

/// Pierre posée en vol : sa face reste visible pendant le trajet vers la chaîne.
/// [size] est la taille native du moment (debout, comme en main) : la face est
/// redessinée à cette taille, jamais étirée ; le quart de tour se fait dans le cadre.
class _FlyingTile extends StatelessWidget {
  const _FlyingTile({required this.tile, required this.size});

  final PlacedTile tile;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return DominoFace(
      first: tile.left,
      second: tile.right,
      width: size.width,
      height: size.height,
      horizontal: size.width > size.height,
    );
  }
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
