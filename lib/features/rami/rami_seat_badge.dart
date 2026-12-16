import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';

import '../../core/avatars/avatar_catalog.dart';
import '../../widgets/turn_avatar.dart';
import 'rami_hand_layout.dart';
import '../../core/i18n/app_language.dart';

/// Ordre de distribution : une carte à gauche, en haut, à droite, puis à moi en bas (#532, #589).
/// Les indices sont ceux des sièges (0 = moi, 1 = Ali à gauche, 2 = Karim en haut, 3 = Sami à droite).
const ramiDealSeatOrder = [1, 2, 3, 0];

/// Position de départ d'un siège adverse sur son bord, de -1 (haut ou gauche) à 1 (bas ou droite).
/// Gauche et droite sont remontés d'un quart de la hauteur du tapis (-0,5) ; le haut est au centre.
const ramiSeatEdgeDefault = {1: -0.5, 2: 0.0, 3: -0.5};

/// Alignement d'un siège adverse sur son bord, à la position [t] (glisser le long du bord).
Alignment ramiSeatEdgeAlignment(int seat, double t) {
  switch (seat) {
    case 1:
      return Alignment(-1, t);
    case 2:
      return Alignment(t, -1);
    case 3:
      return Alignment(1, t);
    default:
      throw ArgumentError.value(
        seat,
        'seat',
        'siège adverse attendu (1 à 3)',
      );
  }
}

/// Nouvelle position d'un siège adverse après un glissé de [delta] sur un tapis de taille [table].
/// Gauche et droite glissent verticalement, le haut horizontalement ; bornée au bord.
double ramiSeatEdgeMove(int seat, double t, Offset delta, Size table) {
  final half = seat == 2 ? table.width / 2 : table.height / 2;
  if (half <= 0) return t;
  final along = seat == 2 ? delta.dx : delta.dy;
  return (t + along / half).clamp(-1.0, 1.0);
}

/// Côté du tapis où s'affiche le badge d'un siège (#589, #838).
/// Sens horaire depuis moi : le joueur suivant est à ma gauche. Mon badge est en bas, à droite de la défausse (#861).
Alignment ramiSeatAlignment(int seat) {
  switch (seat) {
    case 0:
      return Alignment.bottomRight;
    case 1:
    case 2:
    case 3:
      return ramiSeatEdgeAlignment(seat, ramiSeatEdgeDefault[seat]!);
    default:
      throw ArgumentError.value(seat, 'seat', 'siège attendu (0 à 3)');
  }
}

/// Quart de tour du badge (#666) : les sièges latéraux (gauche, droite) sont écrits
/// verticalement, pour libérer de la place pour les cartes. Le haut reste horizontal.
int ramiSeatQuarterTurns(int seat) {
  if (seat == 1) return 3;
  if (seat == 3) return 1;
  return 0;
}

/// Badge d'un siège posé sur le tapis : médaillon d'avatar, agrandi quand c'est son tour (#838).
/// Le pseudo et le nombre de cartes ne sont plus affichés à côté de l'avatar (#887) : ils
/// sont dans le popup ouvert par [onTap], et restent lus par les lecteurs d'écran.
/// Passif et superposé, il ne prend aucune place dans la mise en page.
class RamiSeatBadge extends StatelessWidget {
  const RamiSeatBadge({
    super.key,
    required this.name,
    required this.cards,
    this.avatarId,
    this.avatarState = AvatarState.neutral,
    this.quarterTurns = 0,
    this.active = false,
    this.onTap,
    this.cornerAction,
    this.replacement,
    this.pointsChip,
  });

  final String name;
  final int cards;

  /// Avatar du siège (issue #552) ; absent, le badge reste textuel.
  final String? avatarId;
  final AvatarState avatarState;

  /// Quarts de tour appliqués au badge (#666) : 3 à gauche, 1 à droite, 0 en haut.
  final int quarterTurns;

  /// Joueur dont c'est le tour : médaillon agrandi et pastille dorée (#838).
  final bool active;

  /// Touche sur l'avatar : ouvre le popup du siège (#887).
  final VoidCallback? onTap;

  /// Pastille d'action posée dans le coin haut-droit de l'avatar (#1619), absente hors pose.
  final Widget? cornerAction;

  /// Remplace l'avatar par une commande (#1656), par ex. le bouton Annuler rouge pendant la pose.
  final Widget? replacement;

  /// Valeur des paquets posés, sous l'avatar (#1620) ; absente hors pose avant ouverture.
  final Widget? pointsChip;

  @override
  Widget build(BuildContext context) {
    final id = avatarId;
    final content = id == null
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: active ? const Color(0xFFFFE16B) : const Color(0xFFFFF8E7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: ComicPalette.ink, width: 2),
            ),
            child: Text(
              name,
              style: const TextStyle(
                color: Color(0xFF20284B),
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          )
        : TurnAvatar(
            tone: ComicPalette.ink,
            active: active,
            avatarId: id,
            state: avatarState,
            semanticLabel: name,
            baseSize: ramiMySeatBaseAvatarSize,
            activeSize: ramiMySeatActiveAvatarSize,
          );
    final Widget labelled;
    if (replacement != null) {
      labelled = replacement!;
    } else {
      labelled = Semantics(
        label: tf('ramiSeatBadge', {'name': name, 'cards': '$cards'}),
        button: onTap != null,
        child: ExcludeSemantics(child: content),
      );
    }
    final body = cornerAction == null && pointsChip == null
        ? labelled
        : Stack(
            clipBehavior: Clip.none,
            children: [
              labelled,
              if (cornerAction != null)
                Positioned(top: -14, right: -14, child: cornerAction!),
              if (pointsChip != null)
                Positioned(
                  left: -12,
                  right: -12,
                  bottom: -10,
                  child: Center(child: pointsChip!),
                ),
            ],
          );
    final tappable = onTap == null
        ? body
        : GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: body,
          );
    if (quarterTurns == 0) return tappable;
    return RotatedBox(quarterTurns: quarterTurns, child: tappable);
  }
}
