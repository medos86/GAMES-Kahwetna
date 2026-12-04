import 'package:material_ui/material_ui.dart';
import '../../core/theme/comic_palette.dart';

/// Vrai si le paquet affiche ses deux zones gauche/droite : joker sélectionné et pose permise (#1377).
bool ramiJokerZonesShown({
  required bool eligible,
  required bool jokerSelected,
}) =>
    eligible && jokerSelected;

/// Deux zones pleine hauteur couvrant chaque moitié d'un paquet : le joker part à gauche ou à droite (#1377).
class RamiJokerZones extends StatelessWidget {
  const RamiJokerZones({
    super.key,
    required this.onLeft,
    required this.onRight,
  });

  final VoidCallback onLeft;
  final VoidCallback onRight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _JokerZone(
            zoneKey: const ValueKey('joker-zone-left'),
            glyph: '‹',
            onTap: onLeft,
          ),
        ),
        Expanded(
          child: _JokerZone(
            zoneKey: const ValueKey('joker-zone-right'),
            glyph: '›',
            onTap: onRight,
          ),
        ),
      ],
    );
  }
}

class _JokerZone extends StatelessWidget {
  const _JokerZone({
    required this.zoneKey,
    required this.glyph,
    required this.onTap,
  });

  final Key zoneKey;
  final String glyph;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: zoneKey,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: ComicPalette.gold.withValues(alpha: 0.25),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: ComicPalette.gold, width: 2),
        ),
        child: Center(
          child: Text(
            glyph,
            style: const TextStyle(
              color: ComicPalette.gold,
              fontSize: 32,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}
