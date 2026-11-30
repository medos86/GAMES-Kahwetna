import 'package:material_ui/material_ui.dart';

/// Bouclier héraldique du seuil d'ouverture (#522, #838, #900).
/// Forme d'écu réaliste : bord métallique, reflet et pointe en bas.
/// Passif : aucun événement de clic, le seuil reste lisible en permanence.
class RamiMinOpeningShield extends StatelessWidget {
  const RamiMinOpeningShield({
    super.key,
    required this.minimum,
    required this.label,
  });

  final int minimum;
  final String label;

  static const double width = 30;
  static const double height = 36;

  /// Espace entre le bouclier et la coupe dans l'en-tête (#1184).
  static const double trailingGap = 6;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: const Key('ramiMinOpeningShield'),
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Ombre portée sous l'écu.
            Positioned.fill(
              child: ClipPath(
                clipper: const _ShieldClipper(),
                child: const DecoratedBox(
                  decoration: BoxDecoration(color: Color(0x66000000)),
                ),
              ),
            ),
            // Bord doré (métal).
            Positioned.fill(
              child: ClipPath(
                clipper: const _ShieldClipper(),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFFFFF4C2),
                        Color(0xFFC9A24A),
                        Color(0xFF7A5A1E),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // Champ rouge, en retrait du bord, avec reflet brillant.
            Positioned(
              left: 2.5,
              top: 2.5,
              right: 2.5,
              bottom: 3,
              child: ClipPath(
                clipper: const _ShieldClipper(inset: 0),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFFF0656A),
                        Color(0xFFD62F36),
                        Color(0xFF8E151B),
                      ],
                      stops: [0.0, 0.55, 1.0],
                    ),
                  ),
                  child: Align(
                    alignment: const Alignment(0, -0.45),
                    child: Text(
                      '$minimum',
                      style: const TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 14,
                        height: 1,
                        color: Color(0xFFFFFFFF),
                        shadows: [
                          Shadow(color: Color(0xCC000000), blurRadius: 2),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Reflet blanc en haut à gauche.
            Positioned(
              left: 5,
              top: 4,
              child: Container(
                width: 6,
                height: 9,
                decoration: BoxDecoration(
                  color: const Color(0x55FFFFFF),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Contour d'écu : haut plat légèrement bombé, flancs droits, pointe arrondie.
class _ShieldClipper extends CustomClipper<Path> {
  const _ShieldClipper({this.inset = 0});

  final double inset;

  @override
  Path getClip(Size size) {
    final l = inset;
    final t = inset;
    final r = size.width - inset;
    final b = size.height - inset;
    final w = r - l;
    final path = Path()
      ..moveTo(l, t + 3)
      ..quadraticBezierTo(l + w / 2, t - 2, r, t + 3)
      ..lineTo(r, t + (b - t) * 0.55)
      ..quadraticBezierTo(r, b - 2, l + w / 2, b)
      ..quadraticBezierTo(l, b - 2, l, t + (b - t) * 0.55)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(_ShieldClipper oldClipper) => oldClipper.inset != inset;
}
