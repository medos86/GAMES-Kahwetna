import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/services/feedback_settings.dart';
import '../../../core/theme/comic_palette.dart';
import '../../../game/ludo.dart';
import 'ludo_frame_gauge.dart';

/// Effet lumineux du cadre, du moins au plus important.
enum LudoLightEffect { six, arrival, capture, victory }

/// Effet déclenché par le passage de [before] à [now], et couleur concernée.
(LudoLightEffect, LudoColor)? ludoLightEffect(
  LudoState before,
  LudoState now,
) {
  if (now.rankings.length > before.rankings.length) {
    return (LudoLightEffect.victory, now.rankings.last);
  }
  final note = now.note;
  if (note is CapturedNote && !identical(note, before.note)) {
    return (LudoLightEffect.capture, note.color);
  }
  int arrived(LudoState s, LudoColor c) =>
      s.tokens.where((k) => k.color == c && k.progress == ludoFinish).length;
  for (final color in now.seats) {
    if (arrived(now, color) > arrived(before, color)) {
      return (LudoLightEffect.arrival, color);
    }
  }
  final owner = now.diceOwner;
  if (now.rollId != before.rollId && now.dice == 6 && owner != null) {
    return (LudoLightEffect.six, owner);
  }
  return null;
}

/// Effets courts sur les seules ampoules du cadre : jamais sur les cases,
/// jamais tactiles, coupés par le réglage « Lumières » ou la réduction des
/// animations.
class LudoFrameEffects extends StatefulWidget {
  const LudoFrameEffects({
    super.key,
    required this.game,
    required this.colors,
    this.captureDelayMs = 0,
  });

  final LudoState game;
  final Map<LudoColor, Color> colors;

  /// La lumière de capture part avec la galipette de la victime.
  final int captureDelayMs;

  @override
  State<LudoFrameEffects> createState() => _LudoFrameEffectsState();
}

class _LudoFrameEffectsState extends State<LudoFrameEffects>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(vsync: this);
  Timer? _delay;
  (LudoLightEffect, LudoColor)? _effect;

  @override
  void didUpdateWidget(LudoFrameEffects old) {
    super.didUpdateWidget(old);
    final next = ludoLightEffect(old.game, widget.game);
    if (next == null ||
        !boardLights.value ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    // Un effet en cours n'est remplacé que par un effet au moins aussi important.
    final busy = _run.isAnimating || (_delay?.isActive ?? false);
    if (busy && next.$1.index < _effect!.$1.index) return;
    _delay?.cancel();
    _run.reset();
    _effect = next;
    final wait = next.$1 == LudoLightEffect.capture ? widget.captureDelayMs : 0;
    if (wait == 0) {
      _play();
    } else {
      _delay = Timer(Duration(milliseconds: wait), _play);
    }
  }

  void _play() {
    _run
      ..duration = Duration(
        milliseconds: _effect!.$1 == LudoLightEffect.victory ? 1800 : 1100,
      )
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _delay?.cancel();
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _run,
        builder: (context, _) {
          final effect = _effect;
          if (effect == null || !_run.isAnimating) {
            return const SizedBox.expand();
          }
          return CustomPaint(
            key: const ValueKey('ludo-lights'),
            size: Size.infinite,
            painter: LudoLightsPainter(
              effect: effect.$1,
              color: effect.$2,
              colors: widget.colors,
              t: _run.value,
            ),
          );
        },
      ),
    );
  }
}

class LudoLightsPainter extends CustomPainter {
  const LudoLightsPainter({
    required this.effect,
    required this.color,
    required this.colors,
    required this.t,
  });

  final LudoLightEffect effect;
  final LudoColor color;
  final Map<LudoColor, Color> colors;

  /// Avancée de l'effet, de 0 à 1.
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    // Une seule montée puis descente : pas de clignotement.
    final fade = math.sin(math.pi * t.clamp(0.0, 1.0));
    const count = 4 * ludoBulbsPerColor;
    var i = 0;
    for (final side in LudoColor.values) {
      final metric = ludoGaugePath(size, side).computeMetrics().first;
      for (var b = 0; b < ludoBulbsPerColor; b++, i++) {
        final at = metric
            .getTangentForOffset(
              metric.length * (b + 0.5) / ludoBulbsPerColor,
            )!
            .position;
        final chase = ((i / count - t * 2) % 1.0) < 0.15;
        final (bool on, Color tint) = switch (effect) {
          LudoLightEffect.six => (chase, ComicPalette.yellow),
          LudoLightEffect.arrival => (side == color, colors[color]!),
          LudoLightEffect.capture => (true, ComicPalette.dangerRed),
          LudoLightEffect.victory => (chase || b.isEven, colors[color]!),
        };
        if (!on) continue;
        canvas.drawCircle(
          at,
          5.5,
          Paint()..color = tint.withValues(alpha: fade * 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(LudoLightsPainter old) =>
      old.t != t || old.effect != effect || old.color != color;
}
