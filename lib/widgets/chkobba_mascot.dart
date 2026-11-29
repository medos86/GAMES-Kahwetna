import 'package:material_ui/material_ui.dart';

/// Mascotte GIF du Chkobba (#1120). Animée en boucle, sans pop-in (#1119).
/// Transparente quand l'adversaire est fâché ou très content.
/// [IgnorePointer] : ne bloque jamais les cartes ni les boutons.
class ChkobbaMascot extends StatelessWidget {
  const ChkobbaMascot({
    super.key,
    required this.variant,
    required this.transparent,
    this.size = 72,
    this.semanticLabel = 'Mascotte',
  });

  /// Index de la mascotte (alterne entre les deux GIF).
  final int variant;
  final bool transparent;
  final double size;
  final String semanticLabel;

  static const assets = [
    'assets/images/mascot_reactions/mascot_1.webp',
    'assets/images/mascot_reactions/mascot_2.webp',
  ];

  /// Opacité quand la mascotte est transparente.
  static const transparentOpacity = 0.4;

  static String assetFor(int variant) => assets[variant % assets.length];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Semantics(
        label: semanticLabel,
        excludeSemantics: true,
        child: Opacity(
          opacity: transparent ? transparentOpacity : 1,
          child: Image.asset(
            assetFor(variant),
            width: size,
            height: size,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) {
              return SizedBox(width: size, height: size);
            },
          ),
        ),
      ),
    );
  }
}
