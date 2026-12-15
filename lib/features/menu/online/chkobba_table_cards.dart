import 'package:flutter/material.dart';

import '../../../core/theme/game_style.dart';

/// Choix du type de partie : pastilles BD « Solo » et « En ligne » (#1636, #1714, #1827).
///
/// Style neo-brutalisme : contour épais, ombre dure sans flou, petite pastille
/// compacte (icône + texte court). La pastille sélectionnée se remplit de
/// couleur vive, l'autre reste en papier : l'état actif est lisible d'un coup d'œil.
/// [online] indique le mode courant.
class ChkobbaTableCards extends StatelessWidget {
  const ChkobbaTableCards({
    super.key,
    required this.online,
    required this.onChanged,
  });

  /// Vrai quand « En ligne » est sélectionné.
  final bool online;

  /// Appelé avec `true` pour « En ligne », `false` pour « Solo ».
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final style = GameStyle.current;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _TableChip(
          chipKey: const ValueKey('table-card-solo'),
          title: 'Solo',
          icon: Icons.person,
          active: !online,
          style: style,
          onTap: () => onChanged(false),
        ),
        const SizedBox(width: 10),
        _TableChip(
          chipKey: const ValueKey('table-card-online'),
          title: 'En ligne',
          icon: Icons.wifi,
          active: online,
          style: style,
          onTap: () => onChanged(true),
        ),
      ],
    );
  }
}

class _TableChip extends StatelessWidget {
  const _TableChip({
    required this.chipKey,
    required this.title,
    required this.icon,
    required this.active,
    required this.style,
    required this.onTap,
  });

  final Key chipKey;
  final String title;
  final IconData icon;
  final bool active;
  final GameStyle style;
  final VoidCallback onTap;

  static const double _radius = 999;

  @override
  Widget build(BuildContext context) {
    final ink = style.outline;
    return Semantics(
      button: true,
      selected: active,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: chipKey,
          borderRadius: BorderRadius.circular(_radius),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 14),
            decoration: BoxDecoration(
              gradient: active
                  ? LinearGradient(colors: style.chkobbaGradient)
                  : null,
              color: active ? null : style.surface,
              border: Border.all(color: ink, width: 3),
              borderRadius: BorderRadius.circular(_radius),
              boxShadow: [
                BoxShadow(color: ink, offset: const Offset(0, 3)),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: ink),
                const SizedBox(width: 6),
                Text(
                  title,
                  style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    letterSpacing: 0.4,
                  ),
                ),
                if (active) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.check_circle, size: 16, color: ink),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
