import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/i18n/app_language.dart';
import '../../core/services/card_animations.dart';
import '../../core/theme/comic_palette.dart';
import '../../game/common.dart';
import '../../game/domino.dart';

/// Effet « Passe ! » (#2334) : bulle et secousse du côté du joueur bloqué.
class DominoPassEffect extends StatefulWidget {
  const DominoPassEffect({
    super.key,
    required this.game,
    required this.seat,
    required this.child,
  });

  final DominoState game;
  final Player seat;
  final Widget child;

  @override
  State<DominoPassEffect> createState() => _DominoPassEffectState();
}

class _DominoPassEffectState extends State<DominoPassEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _show = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didUpdateWidget(DominoPassEffect old) {
    super.didUpdateWidget(old);
    final passed =
        widget.game.consecutivePasses > old.game.consecutivePasses &&
            old.game.turn == widget.seat;
    if (passed) _show.forward(from: 0);
  }

  @override
  void dispose() {
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final move =
        cardAnimations.value && !MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _show,
      child: widget.child,
      builder: (context, child) {
        final v = _show.value;
        // Secousse pendant le premier tiers, puis amortie.
        final s = move && v < 0.35 ? v / 0.35 : 0.0;
        return Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            Transform.translate(
              offset: Offset(math.sin(s * math.pi * 6) * 7 * (1 - s), 0),
              child: child,
            ),
            if (_show.isAnimating)
              Positioned.fill(
                child: IgnorePointer(
                  child: Center(
                    child: Transform.scale(
                      scale: move ? math.min(1.0, 0.6 + v * 3) : 1.0,
                      child: const _PassBubble(),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PassBubble extends StatelessWidget {
  const _PassBubble();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: ComicPalette.yellow,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: ComicPalette.ink, width: 3),
          boxShadow: const [
            BoxShadow(color: ComicPalette.ink, offset: Offset(3, 4)),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Text(
            t('passBubble'),
            style: const TextStyle(
              fontFamily: 'Bangers',
              fontSize: 22,
              letterSpacing: 1.5,
              color: ComicPalette.ink,
            ),
          ),
        ),
      ),
    );
  }
}
