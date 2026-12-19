import 'package:material_ui/material_ui.dart';

import '../core/theme/comic_palette.dart';
import '../core/theme/game_style.dart';

/// Ligne « libellé … valeur » des popups de siège (#887, #984), partagée entre
/// la Chkobba et le Rami. [valueKey] permet de cibler la valeur dans les tests.
class SeatInfoLine extends StatelessWidget {
  const SeatInfoLine({
    super.key,
    required this.label,
    required this.value,
    this.valueKey,
  });

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final style = GameStyle.current;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 20,
                letterSpacing: 0.8,
                color: ComicPalette.ink,
              ),
            ),
          ),
          Text(
            value,
            key: valueKey,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: style.felt,
            ),
          ),
        ],
      ),
    );
  }
}
