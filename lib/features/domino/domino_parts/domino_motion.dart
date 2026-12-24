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

/// Rotation d'une pierre posée, en radians (sens horaire positif, comme Flutter) (#2202).
/// En main la pierre est debout, moitié [handTop] en haut. [endFirst] est la moitié
/// affichée en tête dans la case (gauche si [flatTarget], haut sinon). Le sens est
/// déduit de l'orientation finale réelle : il est juste dès la première image.
double dominoPlaceTurn({
  required bool flatTarget,
  required int handTop,
  required int endFirst,
}) {
  final same = handTop == endFirst;
  if (!flatTarget) return same ? 0 : math.pi;
  return same ? -math.pi / 2 : math.pi / 2;
}

/// Hauteur du vol à la progression [t] : 0 au départ et à l'arrivée, 1 au milieu.
double dominoLiftAt(double t) => math.sin(math.pi * t.clamp(0.0, 1.0));

/// Durée d'une pose : assez longue pour voir l'arc et la rotation.
const dominoPlaceDuration = Duration(milliseconds: 520);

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
/// [lift] (pixels) : la pierre décolle en arc, grossit et projette une ombre détachée.
Widget dominoFlightFrame({
  required Size fromSize,
  required double t,
  required double endScale,
  required double turn,
  required Widget Function(Size size) face,
  double lift = 0,
}) {
  final up = lift > 0 ? dominoLiftAt(t) : 0.0;
  final scale = (1 + (endScale - 1) * t) * (1 + 0.18 * up);
  final size = Size(fromSize.width * scale, fromSize.height * scale);
  final frame = Center(
    child: OverflowBox(
      maxWidth: double.infinity,
      maxHeight: double.infinity,
      child: Transform.rotate(
        angle: turn * t,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: lift > 0
              ? DecoratedBox(
                  key: const ValueKey('domino-air-shadow'),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Color.fromRGBO(0, 0, 0, 0.35 * up),
                        blurRadius: 6 + 10 * up,
                        offset: Offset(lift * 0.3 * up, lift * 0.5 * up),
                      ),
                    ],
                  ),
                  child: face(size),
                )
              : face(size),
        ),
      ),
    ),
  );
  if (lift <= 0) return frame;
  return Transform.translate(offset: Offset(0, -lift * up), child: frame);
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
/// redessinée à cette taille, jamais étirée ; la rotation se fait dans le cadre.
class _FlyingTile extends StatelessWidget {
  const _FlyingTile({required this.tile, required this.size});

  final PlacedTile tile;
  final Size size;

  @override
  Widget build(BuildContext context) {
    return DominoFace(
      first: tile.a,
      second: tile.b,
      width: size.width,
      height: size.height,
      horizontal: size.width > size.height,
    );
  }
}

/// Pierre en vol face cachée : même dos que la pioche et la main adverse.
class _FlyingBack extends StatelessWidget {
  const _FlyingBack();

  @override
  Widget build(BuildContext context) => const DominoBack();
}
