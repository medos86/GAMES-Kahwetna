// Emplacement « + » du tapis : apparaît quand la sélection est un paquet valide, tap = pose.
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Couleur du joueur « Toi » (siège 0), reprise pour l'emplacement de pose.
const ramiPoseSlotColor = ramiPoseSlotBlue;

class RamiPoseSlot extends StatelessWidget {
  const RamiPoseSlot({
    super.key,
    required this.width,
    required this.height,
    required this.onTap,
  });

  final double width;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: ramiPoseSlotColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ramiPoseSlotColor, width: 2),
        ),
        child: const Icon(Icons.add, color: ramiPoseSlotColor, size: 28),
      ),
    );
  }
}

/// Couche semi-transparente sur la moitié haute du tapis : les paquets restent visibles dessous.
/// Le « + » occupe toute la largeur du tapis et un quart de sa longueur (height).
/// Un tap n'importe où dans la couche pose la combinaison sélectionnée (#1322).
class RamiPoseOverlay extends StatelessWidget {
  const RamiPoseOverlay({
    super.key,
    required this.width,
    required this.height,
    required this.onTap,
  });

  final double width;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        color: ramiPoseSlotColor.withValues(alpha: 0.12),
        alignment: Alignment.center,
        child: RamiPoseSlot(width: width, height: height, onTap: onTap),
      ),
    );
  }
}
