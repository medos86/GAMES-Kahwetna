import 'package:flutter/material.dart';

import '../../../core/theme/comic_palette.dart';
import '../../../widgets/comic/comic_panel.dart';

/// Ombre légère des cases du dashboard (#2350).
const statsShadow = Offset(0, 2);

/// Case BD allégée : contour fin et ombre discrète (#2350).
class StatsCard extends StatelessWidget {
  const StatsCard({
    super.key,
    required this.child,
    this.color = ComicPalette.white,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ComicPanel(
      color: color,
      radius: 14,
      shadowOffset: statsShadow,
      outlineWidth: 2,
      padding: padding,
      child: SizedBox(width: double.infinity, child: child),
    );
  }
}
