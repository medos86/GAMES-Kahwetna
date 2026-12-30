import 'package:material_ui/material_ui.dart';

import '../../core/avatars/avatar_catalog.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/coinche.dart';
import '../../widgets/avatar_view.dart';
import 'coinche_contract_label.dart';
import 'coinche_layout.dart';

/// Avatar de l'annonceur dans un anneau 3D vert (coéquipier) ou rouge (adversaire) (#1186).
class CoincheBidderBadge extends StatelessWidget {
  const CoincheBidderBadge({
    super.key,
    required this.seat,
    required this.avatarId,
    required this.name,
    this.me = Seat.south,
  });

  final Seat seat;
  final String avatarId;
  final String name;

  /// Siège du joueur local, pour la couleur de l'anneau (#2360).
  final Seat me;

  static const double avatarSize = 30;

  @override
  Widget build(BuildContext context) {
    final tone = coincheBidderRingColor(seat, me);
    final light = Color.lerp(tone, ComicPalette.white, 0.45)!;
    final dark = Color.lerp(tone, ComicPalette.ink, 0.35)!;
    return Container(
      key: const Key('coincheBidderRing'),
      width: avatarSize + 6,
      height: avatarSize + 6,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, tone, dark],
        ),
        boxShadow: [
          BoxShadow(
            color: ComicPalette.ink.withValues(alpha: 0.4),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipOval(
        child: AvatarView(
          avatarId: avatarId,
          state: AvatarState.neutral,
          size: avatarSize,
          semanticLabel: name,
        ),
      ),
    );
  }
}

/// Contrat (valeur + couleur) à côté de l'annonceur, affiché pendant toute la manche (#2098).
/// Vide pour les autres sièges et tant qu'il n'y a pas d'annonce.
class CoincheBidderTag extends StatelessWidget {
  const CoincheBidderTag({
    super.key,
    required this.seat,
    required this.contract,
  });

  final Seat seat;
  final Contract? contract;

  @override
  Widget build(BuildContext context) {
    final c = contract;
    if (c == null || c.seat != seat) return const SizedBox.shrink();
    return Container(
      key: const Key('coincheBidderTag'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFF152646), width: 2),
      ),
      child: Text(
        coincheCornerTitle(c),
        style: const TextStyle(
          color: Color(0xFF152646),
          fontWeight: FontWeight.w900,
          fontSize: 12,
        ),
      ),
    );
  }
}
