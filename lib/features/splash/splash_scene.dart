import 'package:flutter/material.dart';

import '../menu/menu_models.dart';

/// Taille de l'image de fond en pixels : repère commun de toutes les animations de la table.
const double kSplashSceneWidth = 774;
const double kSplashSceneHeight = 1376;

/// Pile de cartes posée sur la table (coordonnées de l'image).
const Offset kTablePileCenter = Offset(400, 835);

/// Main du joueur à lunettes où la carte est distribuée (coordonnées de l'image).
const Offset kDealTarget = Offset(290, 920);

/// Centres des bulles de réaction (coordonnées de l'image) : près du joueur au béret et du joueur en haut à droite.
const Offset kReactionLeft = Offset(110, 520);
const Offset kReactionRight = Offset(690, 470);

const String kSplashCardAsset = 'assets/images/cards_rami/card_back_blue.webp';
const String kSplashReactionLeftAsset = 'assets/images/reactions/hahaha.png';
const String kSplashReactionRightAsset = 'assets/images/reactions/oh_wow.png';

/// Durée d'un cycle complet de la scène : distribution puis réactions.
const Duration kSplashSceneCycle = Duration(milliseconds: 4200);

/// Intensité (0 à 1) d'un élément sur la fenêtre [start, end] du cycle :
/// monte, tient, puis redescend. Vaut 0 hors de la fenêtre.
double splashPulse(double t, double start, double end) {
  if (t < start || t > end) return 0;
  final u = (t - start) / (end - start);
  if (u < 0.2) return Curves.easeOut.transform(u / 0.2);
  if (u > 0.8) return 1 - Curves.easeIn.transform((u - 0.8) / 0.2);
  return 1;
}

/// Position de la carte distribuée : elle part de la pile et arrive à la main
/// pendant la première partie du cycle.
Offset splashCardPosition(double t) {
  final u = Curves.easeInOut.transform((t / 0.35).clamp(0.0, 1.0));
  return Offset.lerp(kTablePileCenter, kDealTarget, u)!;
}

/// Scène de la table : fond zoomé, une carte distribuée et des bulles de réaction.
class SplashTableScene extends StatefulWidget {
  const SplashTableScene({super.key, required this.zoom});

  /// Zoom lent de la table, piloté par l'écran d'ouverture (0 à 1).
  final Animation<double> zoom;

  @override
  State<SplashTableScene> createState() => _SplashTableSceneState();
}

class _SplashTableSceneState extends State<SplashTableScene>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cycle = AnimationController(
    vsync: this,
    duration: kSplashSceneCycle,
  )..repeat();

  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: kSplashSceneWidth,
          height: kSplashSceneHeight,
          child: AnimatedBuilder(
            animation: Listenable.merge([widget.zoom, _cycle]),
            builder: (context, _) {
              final t = _cycle.value;
              final zoom = Curves.easeInOut.transform(widget.zoom.value);
              return Transform.scale(
                scale: 1.0 + 0.08 * zoom,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _background(),
                    _card(t),
                    _bubble(
                      kReactionLeft,
                      kSplashReactionLeftAsset,
                      splashPulse(t, 0.25, 0.55),
                    ),
                    _bubble(
                      kReactionRight,
                      kSplashReactionRightAsset,
                      splashPulse(t, 0.6, 0.95),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _background() {
    return Image.asset(
      kSplashBackgroundAsset,
      fit: BoxFit.fill,
      errorBuilder: (_, error, __) => ColoredBox(
        color: const Color(0xFF2BB8EA),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            // Diagnostic temporaire : affiche la raison exacte si l'image ne se charge pas.
            child: Text(
              'Fond introuvable : $error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(double t) {
    const w = 70.0;
    const h = 100.0;
    final pos = splashCardPosition(t);
    return Positioned(
      left: pos.dx - w / 2,
      top: pos.dy - h / 2,
      width: w,
      height: h,
      child: Opacity(
        opacity: splashPulse(t, 0, 0.5),
        child: Image.asset(kSplashCardAsset, fit: BoxFit.contain),
      ),
    );
  }

  Widget _bubble(Offset center, String asset, double opacity) {
    const size = 120.0;
    return Positioned(
      left: center.dx - size / 2,
      top: center.dy - size / 2,
      width: size,
      height: size,
      child: Transform.scale(
        scale: 0.5 + 0.5 * opacity,
        child: Opacity(
          opacity: opacity,
          child: Image.asset(asset, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
