import 'package:flutter/material.dart';

import '../../widgets/pulse_glow.dart';

/// Bouton Annuler qui remplace l'avatar pendant la pose (#1656) : disque rouge 3D,
/// symbole ✕ gras au centre, halo qui pulse pour attirer l'attention.
class RamiCancelOrb extends StatelessWidget {
  const RamiCancelOrb({
    super.key,
    required this.label,
    required this.onTap,
    this.size = 40,
  });

  /// Libellé lu par les lecteurs d'écran et affiché en infobulle.
  final String label;
  final VoidCallback onTap;
  final double size;

  static const Color _glow = Color(0xFFFF3B3B);
  static const Color _rim = Color(0xFF5A0E14);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: true,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: label,
          child: PulseGlow(
            active: true,
            color: _glow,
            radius: size / 2,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: SizedBox(
                width: size,
                height: size,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      center: Alignment(-0.3, -0.4),
                      colors: [
                        Color(0xFFFF7A7A),
                        Color(0xFFE63946),
                        Color(0xFF9E1B24),
                      ],
                      stops: [0, 0.55, 1],
                    ),
                    border: Border.all(color: _rim, width: 2),
                    boxShadow: const [
                      BoxShadow(
                        color: _rim,
                        offset: Offset(0, 3),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: size * 0.12,
                        left: size * 0.2,
                        child: Container(
                          width: size * 0.3,
                          height: size * 0.18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.45),
                          ),
                        ),
                      ),
                      Text(
                        '✕',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: size * 0.5,
                          fontWeight: FontWeight.w900,
                          height: 1,
                          shadows: const [
                            Shadow(color: _rim, offset: Offset(0, 1.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
