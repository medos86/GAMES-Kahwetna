import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../game/chkobba_showcase.dart';

/// Célébration plein tapis (#1189) : grand WebP transparent posé sur le feutre.
/// Cycle complet : entrée en zoom, maintien, puis sortie (zoom arrière + fondu)
/// qui se termine exactement à la fin de [lifetime] (#1204).
/// [IgnorePointer] : ne bloque jamais les cartes ni les boutons.
class ChkobbaShowcaseOverlay extends StatefulWidget {
  const ChkobbaShowcaseOverlay({
    super.key,
    required this.showcase,
    this.widthFactor = 0.8,
    this.lifetime = defaultLifetime,
    this.trigger = 0,
  });

  final ChkobbaShowcase showcase;

  /// Compteur de déclenchement (#1542) : tout changement relance l'animation
  /// depuis le début, même si la célébration est identique.
  final int trigger;

  /// Part de la largeur du tapis occupée par la célébration.
  final double widthFactor;

  /// Durée totale de la célébration, entrée et sortie comprises.
  final Duration lifetime;

  /// Animation entière (3 s) puis fondu : jamais coupée (#1660).
  static const defaultLifetime =
      showcaseAnimationDuration + showcaseExitDuration;
  static const enterDuration = Duration(milliseconds: 450);
  static const exitDuration = showcaseExitDuration;
  static const tilt = -0.05;
  static const shadowOffset = Offset(0, 10);
  static const shadowBlur = 10.0;

  static const _logo = 'assets/images/chkobba_reactions/chkobba_logo.webp';
  static const _lizard = 'assets/images/chkobba_reactions/lizard_seven.webp';
  static const _lizardMissed =
      'assets/images/chkobba_reactions/lizard_missed.webp';

  static String assetFor(ChkobbaShowcase showcase) => switch (showcase) {
        ChkobbaShowcase.chkobba => _logo,
        ChkobbaShowcase.seven => _lizard,
        ChkobbaShowcase.missed => _lizardMissed,
      };

  @override
  State<ChkobbaShowcaseOverlay> createState() => _ChkobbaShowcaseOverlayState();
}

class _ChkobbaShowcaseOverlayState extends State<ChkobbaShowcaseOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.lifetime,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!MediaQuery.disableAnimationsOf(context)) _controller.forward();
  }

  @override
  void didUpdateWidget(ChkobbaShowcaseOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final asset = ChkobbaShowcaseOverlay.assetFor(widget.showcase);
    final image = Stack(
      alignment: Alignment.center,
      children: [
        // Ombre portée : même silhouette que l'image, floue et sombre.
        Transform.translate(
          offset: ChkobbaShowcaseOverlay.shadowOffset,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: ChkobbaShowcaseOverlay.shadowBlur,
              sigmaY: ChkobbaShowcaseOverlay.shadowBlur,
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
    );

    return IgnorePointer(
      child: FractionallySizedBox(
        widthFactor: widget.widthFactor,
        child: AnimatedBuilder(
          animation: _controller,
          child: image,
          builder: (context, child) {
            final total = widget.lifetime.inMilliseconds.toDouble();
            final elapsed = _controller.value * total;
            final enterMs =
                ChkobbaShowcaseOverlay.enterDuration.inMilliseconds.toDouble();
            final exitMs =
                ChkobbaShowcaseOverlay.exitDuration.inMilliseconds.toDouble();
            final exitStart = total - exitMs;

            // Entrée : 0 → 1 (zoom avec rebond). Sortie : 0 → 1 (zoom arrière, fondu).
            final enterRatio = (elapsed / enterMs).clamp(0.0, 1.0);
            final enterLinear = still ? 1.0 : enterRatio;
            final enter = Curves.easeOutBack.transform(enterLinear);
            final exitRatio = ((elapsed - exitStart) / exitMs).clamp(0.0, 1.0);
            final exit = still ? 0.0 : Curves.easeIn.transform(exitRatio);

            return Opacity(
              opacity: (enter.clamp(0.0, 1.0) * (1 - exit)).clamp(0.0, 1.0),
              child: Transform.rotate(
                angle: ChkobbaShowcaseOverlay.tilt * (1 - enterLinear),
                child: Transform.scale(
                  scale: (0.6 + 0.4 * enter) * (1 - 0.2 * exit),
                  child: child,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
