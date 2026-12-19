import 'package:flutter/material.dart';

/// Anneau 3D couleur du joueur autour de son avatar (#1998).
/// Partagé par le tableau Chkobba et le score du Domino.
class PlayerRing extends StatelessWidget {
  const PlayerRing({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            Color.lerp(color, Colors.white, 0.45)!,
            color,
            Color.lerp(color, Colors.black, 0.35)!,
          ],
        ),
        boxShadow: const [
          BoxShadow(color: Colors.black54, offset: Offset(0, 3), blurRadius: 2),
        ],
      ),
      child: child,
    );
  }
}
