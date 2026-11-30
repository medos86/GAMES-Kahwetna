import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../game/chkobba_showcase.dart';

/// Célébration plein tapis (#1189) : grand WebP transparent posé sur le feutre.
/// Entrée en zoom, légère rotation et ombre portée pour l'effet « collé au tapis ».
/// [IgnorePointer] : ne bloque jamais les cartes ni les boutons.
class ChkobbaShowcaseOverlay extends StatelessWidget {
  const ChkobbaShowcaseOverlay({
    super.key,
    required this.showcase,
    this.widthFactor = 0.8,
  });

  final ChkobbaShowcase showcase;

  /// Part de la largeur du tapis occupée par la célébration.
  final double widthFactor;

  static const enterDuration = Duration(milliseconds: 450);
  static const tilt = -0.05;
  static const shadowOffset = Offset(0, 10);
  static const shadowBlur = 10.0;

  static const _logo = 'assets/images/chkobba_reactions/chkobba_logo.webp';
  static const _lizard = 'assets/images/chkobba_reactions/lizard_seven.webp';

  static String assetFor(ChkobbaShowcase showcase) => switch (showcase) {
        ChkobbaShowcase.chkobba => _logo,
        ChkobbaShowcase.seven => _lizard,
      };

  @override
  Widget build(BuildContext context) {
    final asset = assetFor(showcase);
    return IgnorePointer(
      child: FractionallySizedBox(
        widthFactor: widthFactor,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: enterDuration,
          curve: Curves.easeOutBack,
          builder: (context, t, child) => Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.rotate(
              angle: tilt * (1 - t),
              child: Transform.scale(scale: 0.6 + 0.4 * t, child: child),
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Ombre portée : même silhouette que l'image, floue et sombre.
              Transform.translate(
                offset: shadowOffset,
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: shadowBlur,
                    sigmaY: shadowBlur,
                  ),
                  child: ColorFiltered(
                    colorFilter: const ColorFilter.mode(
                      Color(0x99000000),
                      BlendMode.srcIn,
                    ),
                    child: Image.asset(asset, fit: BoxFit.contain),
                  ),
                ),
              ),
              Image.asset(
                asset,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                semanticLabel: 'Célébration Chkobba',
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
