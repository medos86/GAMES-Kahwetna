import 'package:material_ui/material_ui.dart';

import '../core/reactions/reaction_mood.dart';
import '../core/services/card_animations.dart';

/// Durée de l'apparition du sticker (#760, #788 : plus lente pour bien la voir).
const Duration reactionPopDuration = Duration(milliseconds: 450);

/// Échelle de départ : le sticker part petit et grossit jusqu'à sa taille (#788).
const double reactionPopStartScale = 0.2;

/// Iguane animé dans une bulle 3D, affiché près d'un avatar (#760).
///
/// Une seule apparition : échelle 0,2 → 1 avec rebond, sans boucle ni clignotement.
/// Réduire les animations (système ou réglage de l'app) : affichage immédiat.
/// [IgnorePointer] : ne bloque jamais les cartes ni les boutons.
/// Sans humeur ([mood] nul) : rien n'est rendu, aucune place n'est réservée.
class ReactionSticker extends StatelessWidget {
  const ReactionSticker({
    super.key,
    required this.mood,
    this.size = 76,
    this.semanticLabel = 'Réaction',
  });

  final ReactionMood? mood;
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final current = mood;
    if (current == null) return const SizedBox.shrink();
    final reduce = MediaQuery.disableAnimationsOf(context);
    final animate = cardAnimations.value && !reduce;
    final begin = animate ? reactionPopStartScale : 1.0;
    final duration = animate ? reactionPopDuration : Duration.zero;
    return IgnorePointer(
      child: Semantics(
        label: semanticLabel,
        excludeSemantics: true,
        child: TweenAnimationBuilder<double>(
          key: ValueKey(current),
          tween: Tween<double>(begin: begin, end: 1),
          duration: duration,
          curve: Curves.easeOutBack,
          builder: (context, scale, child) {
            return Transform.scale(scale: scale, child: child);
          },
          child: _Bubble(
            ring: _ringColor(current),
            size: size,
            child: Image.asset(
              current.assetPath,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Couleur de l'anneau selon l'animation jouée.
Color _ringColor(ReactionMood mood) {
  return switch (reactionAssetNames[mood]) {
    'content' => const Color(0xFFF5C842),
    'fache' => const Color(0xFFDC2626),
    _ => const Color(0xFFE0218A),
  };
}

/// Cadre rond en relief : contour noir épais, anneau dégradé, reflet de bulle.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.ring, required this.size, required this.child});

  final Color ring;
  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const black = Color(0xFF000000);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2.5),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: black,
        // Ombre dure, sans flou : relief bande dessinée.
        boxShadow: [BoxShadow(color: black, offset: Offset(0, 4))],
      ),
      child: Container(
        padding: EdgeInsets.all(size * 0.07),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(ring, const Color(0xFFFFFFFF), 0.45)!,
              ring,
              Color.lerp(ring, black, 0.4)!,
            ],
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(shape: BoxShape.circle, color: black),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFFFFF8E1)),
                child,
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(-0.55, -0.65),
                      radius: 0.45,
                      colors: [Color(0xAAFFFFFF), Color(0x00FFFFFF)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
