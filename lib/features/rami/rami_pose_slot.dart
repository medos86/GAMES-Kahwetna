// Emplacement « + » du tapis : apparaît quand la sélection est un paquet valide, tap = pose.
import 'package:material_ui/material_ui.dart';

/// Couleur du joueur « Toi » (siège 0), reprise pour l'emplacement de pose.
const ramiPoseSlotColor = Color(0xFF60A5FA);

class RamiPoseSlot extends StatelessWidget {
  const RamiPoseSlot({super.key, required this.width, required this.onTap});

  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.4;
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
