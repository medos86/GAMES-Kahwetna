import 'coinche_bid_summary.dart';
import 'package:material_ui/material_ui.dart';

import '../../game/coinche.dart';
import 'coinche_card_view.dart';

/// Bouclier de l'annonce de la Belote (#1233) : valeur au-dessus, symbole 3D
/// de la couleur d'atout en dessous. Passif, comme le bouclier du Rami.
class CoincheContractSuitShield extends StatelessWidget {
  const CoincheContractSuitShield({
    super.key,
    required this.value,
    required this.mode,
    required this.label,
  });

  final int value;
  final Suit mode;
  final String label;

  static const double width = 30;
  static const double height = 36;

  @override
  Widget build(BuildContext context) {
    final suitColor = coincheSuitColor(mode);
    final light = Color.lerp(suitColor, Colors.white, 0.45)!;
    final dark = Color.lerp(suitColor, Colors.black, 0.35)!;
    final symbol = coincheSuitSymbol(mode);

    return Semantics(
      key: const Key('coincheContractSuitShield'),
      label: label,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height,
        child: ClipPath(
          clipper: const _ShieldClipper(),
          child: DecoratedBox(
            decoration: const BoxDecoration(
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
            child: Padding(
              padding: const EdgeInsets.all(2.5),
              child: DecoratedBox(
                decoration: const BoxDecoration(color: Color(0xFFFFFBF0)),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      coincheValueText(value),
                      style: const TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 11,
                        height: 1,
                        color: Color(0xFF3B2A0C),
                      ),
                    ),
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        // Épaisseur 3D : copies sombres décalées vers le bas.
                        for (final depth in [3.0, 2.0, 1.0])
                          Transform.translate(
                            offset: Offset(0, depth),
                            child: Text(
                              symbol,
                              style: TextStyle(
                                fontSize: 20,
                                height: 1,
                                color: dark,
                              ),
                            ),
                          ),
                        // Face brillante : dégradé clair vers sombre.
                        ShaderMask(
                          blendMode: BlendMode.srcIn,
                          shaderCallback: (rect) => LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [light, suitColor, dark],
                          ).createShader(rect),
                          child: Text(
                            symbol,
                            style: const TextStyle(
                              fontSize: 20,
                              height: 1,
                              color: Color(0xFFFFFFFF),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Contour d'écu : haut plat légèrement bombé, flancs droits, pointe arrondie.
class _ShieldClipper extends CustomClipper<Path> {
  const _ShieldClipper();

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    return Path()
      ..moveTo(0, 3)
      ..quadraticBezierTo(w / 2, -2, w, 3)
      ..lineTo(w, h * 0.55)
      ..quadraticBezierTo(w, h - 2, w / 2, h)
      ..quadraticBezierTo(0, h - 2, 0, h * 0.55)
      ..close();
  }

  @override
  bool shouldReclip(_ShieldClipper oldClipper) => false;
}
