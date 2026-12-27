import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';

/// « +14 » qui jaillit sous une plaque quand son équipe ramasse des points.
class CoincheScorePop extends StatefulWidget {
  const CoincheScorePop({super.key, required this.points});

  final int points;

  @override
  State<CoincheScorePop> createState() => _CoincheScorePopState();
}

class _CoincheScorePopState extends State<CoincheScorePop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  int _gain = 0;

  @override
  void didUpdateWidget(CoincheScorePop old) {
    super.didUpdateWidget(old);
    final gain = widget.points - old.points;
    if (gain <= 0 || MediaQuery.disableAnimationsOf(context)) return;
    _gain = gain;
    _anim.forward(from: 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          if (!_anim.isAnimating) return const SizedBox.shrink();
          final v = _anim.value;
          return Opacity(
            opacity: v < 0.7 ? 1 : (1 - v) / 0.3,
            child: Transform.translate(
              offset: Offset(0, 14 * v),
              child: Transform.scale(
                scale: Curves.elasticOut.transform((v * 2).clamp(0.0, 1.0)),
                child: Text(
                  '+$_gain',
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontFamily: 'Bangers',
                    fontSize: 24,
                    color: ComicPalette.yellow,
                    shadows: [
                      Shadow(color: ComicPalette.ink, offset: Offset(2, 2)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}
