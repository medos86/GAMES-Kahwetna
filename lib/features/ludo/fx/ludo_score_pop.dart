import 'package:material_ui/material_ui.dart';

import '../../../core/theme/comic_palette.dart';

/// « +6 » (avancée) ou « −23 » (capture) qui jaillit du score (#2300).
class LudoScorePop extends StatefulWidget {
  const LudoScorePop({super.key, required this.cells});

  final int cells;

  @override
  State<LudoScorePop> createState() => _LudoScorePopState();
}

class _LudoScorePopState extends State<LudoScorePop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  int _gain = 0;

  @override
  void didUpdateWidget(LudoScorePop old) {
    super.didUpdateWidget(old);
    final gain = widget.cells - old.cells;
    if (gain == 0 || MediaQuery.disableAnimationsOf(context)) return;
    _gain = gain;
    _anim.forward(from: 0);
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: AnimatedBuilder(
          animation: _anim,
          builder: (context, _) {
            if (!_anim.isAnimating) return const SizedBox.shrink();
            final v = _anim.value;
            return Opacity(
              opacity: v < 0.7 ? 1 : (1 - v) / 0.3,
              child: Transform.translate(
                offset: Offset(18, -18 * v),
                child: Transform.scale(
                  scale: Curves.elasticOut.transform((v * 2).clamp(0.0, 1.0)),
                  child: Text(
                    _gain > 0 ? '+$_gain' : '−${-_gain}',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      fontFamily: 'Bangers',
                      fontSize: 24,
                      color: _gain > 0 ? ComicPalette.yellow : ComicPalette.red,
                      shadows: const [
                        Shadow(color: ComicPalette.ink, offset: Offset(2, 2)),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
}
