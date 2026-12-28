import 'package:material_ui/material_ui.dart';

import '../../../core/theme/comic_palette.dart';
import '../../../game/ludo.dart';
import 'ludo_frame_gauge.dart';

/// Gros « 42 % » d'avancée sur la carte joueur (#2299).
class LudoScore extends StatelessWidget {
  const LudoScore({
    super.key,
    required this.game,
    required this.color,
    required this.fill,
  });

  final LudoState game;
  final LudoColor color;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final percent = (ludoColorProgress(game, color) * 100).round();
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 900);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: percent.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '${value.round()}%',
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontFamily: 'Bangers',
            fontSize: 22,
            color: fill,
            shadows: const [
              Shadow(color: ComicPalette.ink, offset: Offset(1.5, 1.5)),
            ],
          ),
        ),
      ),
    );
  }
}
