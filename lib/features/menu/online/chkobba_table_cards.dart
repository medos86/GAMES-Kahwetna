import 'package:flutter/material.dart';

import '../../../widgets/comic_button.dart';

/// Choix du type de partie Chkobba : deux segments « Solo » et « En ligne »
/// (#1636, #1714, #1827, #1869), de largeur et hauteur fixes.
///
/// Le segment actif est en variante « neutral » (texte et ombre encre) ; l'inactif
/// est « white ». Aucune coche, et le jaune reste réservé au bouton « Lancer ».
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
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Expanded(
            child: _TableChip(
              chipKey: const ValueKey('table-card-solo'),
              title: 'Solo',
              icon: Icons.person,
              active: !online,
              onTap: () => onChanged(false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _TableChip(
              chipKey: const ValueKey('table-card-online'),
              title: 'En ligne',
              icon: Icons.wifi,
              active: online,
              onTap: () => onChanged(true),
            ),
          ),
        ],
      ),
    );
  }
}

class _TableChip extends StatelessWidget {
  const _TableChip({
    required this.chipKey,
    required this.title,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final Key chipKey;
  final String title;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: chipKey,
      button: true,
      selected: active,
      child: ComicButton(
        label: title,
        icon: icon,
        variant: active ? ComicButtonVariant.neutral : ComicButtonVariant.white,
        onPressed: onTap,
      ),
    );
  }
}
