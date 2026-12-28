import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/comic_palette.dart';

/// Flamme derrière le dé après un 6 (#2303) : plus forte au 2e, avec « ! »
/// car le 3e fait perdre le tour. Animation finie : le plateau reste au repos.
class LudoSixFlame extends StatelessWidget {
  const LudoSixFlame({super.key, required this.sixes, required this.child});

  final int sixes;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final level = sixes.clamp(0, 2);
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        if (level > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: TweenAnimationBuilder<double>(
                key: ValueKey('ludo-flame:$level'),
                tween: Tween(begin: 0, end: 1),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 1600),
                builder: (context, v, _) =>
                    CustomPaint(painter: _FlamePainter(v, level)),
              ),
            ),
          ),
        child,
        if (level == 2)
          const Positioned(
            top: -8,
            right: -4,
            child: IgnorePointer(
              child: Text(
                '!',
                style: TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: 30,
                  color: ComicPalette.red,
                  shadows: [
                    Shadow(color: ComicPalette.ink, offset: Offset(2, 2)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FlamePainter extends CustomPainter {
  const _FlamePainter(this.v, this.level);

  final double v;
  final int level;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = size.shortestSide * 0.46;
    void star(Color color, double boost, double phase) {
      const spikes = 11;
      final path = Path();
      for (var i = 0; i <= spikes * 2; i++) {
        final flicker = math.sin(v * math.pi * 6 + i * 1.7 + phase) * 3;
        final r = i.isEven ? base + boost * level + flicker : base;
        final p = c + Offset.fromDirection(i * math.pi / spikes, r);
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path..close(), Paint()..color = color);
    }

    star(level == 2 ? ComicPalette.red : ComicPalette.orange, 8, 0);
    star(ComicPalette.yellow, 3.5, 2);
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.v != v || old.level != level;
}
