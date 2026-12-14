import 'package:flutter/widgets.dart';

/// Gif de fin de match Domino (issue #1765) : victoire ou défaite, WebP animé à fond transparent.
class DominoEndGif extends StatelessWidget {
  const DominoEndGif({super.key, required this.won, this.height = 150});

  final bool won;
  final double height;

  /// Chemin de l'asset selon le résultat.
  static String assetFor({required bool won}) => won
      ? 'assets/images/domino_end/domino_win.webp'
      : 'assets/images/domino_end/domino_lose.webp';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetFor(won: won),
      key: Key(won ? 'domino-end-win' : 'domino-end-lose'),
      height: height,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    );
  }
}
