import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';

/// En-tête d'un écran de préparation : mascotte et nom du jeu (#2206).
class GameHero extends StatelessWidget {
  const GameHero({super.key, required this.title, this.mascotAsset});

  final String title;
  final String? mascotAsset;

  @override
  Widget build(BuildContext context) {
    final asset = mascotAsset;
    return Semantics(
      header: true,
      label: title,
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (asset != null) ...[
            Image.asset(asset, height: 104, excludeFromSemantics: true),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Transform.rotate(
                angle: -0.07,
                child: Stack(
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: _style.copyWith(
                        foreground: Paint()
                          ..style = PaintingStyle.stroke
                          ..strokeWidth = 8
                          ..strokeJoin = StrokeJoin.round
                          ..color = ComicPalette.ink,
                      ),
                    ),
                    Text(
                      title.toUpperCase(),
                      style: _style.copyWith(color: ComicPalette.white),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _style = TextStyle(
    fontFamily: 'Bangers',
    fontSize: 48,
    letterSpacing: 2,
  );
}
