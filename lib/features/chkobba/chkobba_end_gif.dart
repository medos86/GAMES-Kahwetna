import 'package:flutter/widgets.dart';

/// Gif de fin de partie Chkobba (issue #1760) : victoire ou défaite, WebP animé à fond transparent.
class ChkobbaEndGif extends StatelessWidget {
  const ChkobbaEndGif({super.key, required this.won, this.height = 150});

  final bool won;
  final double height;

  /// Chemin de l'asset selon le résultat.
  static String assetFor({required bool won}) => won
      ? 'assets/images/chkobba_end/chkobba_win.webp'
      : 'assets/images/chkobba_end/chkobba_lose.webp';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      assetFor(won: won),
      key: Key(won ? 'chkobba-end-win' : 'chkobba-end-lose'),
      height: height,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      excludeFromSemantics: true,
    );
  }
}
