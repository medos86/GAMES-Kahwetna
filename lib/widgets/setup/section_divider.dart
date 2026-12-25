import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';

/// Séparateur titré entre deux blocs d'un écran de préparation (#2206).
class SectionDivider extends StatelessWidget {
  const SectionDivider({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    const line = Expanded(
      child: ColoredBox(color: ComicPalette.ink, child: SizedBox(height: 3)),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Bangers',
              fontSize: 22,
              letterSpacing: 1.2,
              color: ComicPalette.ink,
            ),
          ),
        ),
        line,
      ],
    );
  }
}
