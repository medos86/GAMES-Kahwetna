import 'package:material_ui/material_ui.dart';

import '../../core/avatars/avatar_catalog.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/coinche.dart';
import '../../widgets/avatar_view.dart';
import 'coinche_contract_label.dart';

/// Avatar de l'annonceur dans un anneau 3D vert (coéquipier) ou rouge (adversaire) (#1186).
class CoincheBidderBadge extends StatelessWidget {
  const CoincheBidderBadge({
    super.key,
    required this.seat,
    required this.avatarId,
    required this.name,
  });

  final Seat seat;
  final String avatarId;
  final String name;

  static const double avatarSize = 30;

  @override
  Widget build(BuildContext context) {
    final tone = coincheBidderRingColor(seat);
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
