import 'package:material_ui/material_ui.dart';

import '../core/theme/comic_palette.dart';

/// Tag « #4827 » : petit et estompé, pour ne pas le confondre avec le pseudo.
class PseudoTagText extends StatelessWidget {
  const PseudoTagText({super.key, required this.tag});

  final String tag;

  @override
  Widget build(BuildContext context) {
    return Text(
      '#$tag',
      key: const Key('pseudo-tag'),
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: ComicPalette.ink.withValues(alpha: 0.55),
      ),
    );
  }
}
