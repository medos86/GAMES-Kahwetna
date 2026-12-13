import 'package:flutter/material.dart';

import '../../../core/theme/game_style.dart';

/// Choix du type de partie : cartes « Solo » et « En ligne » (#1636, #1714).
///
/// Ne navigue plus : la carte sélectionnée est affichée (active), et le menu
/// change son contenu en conséquence. [online] indique le mode courant.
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
      children: [
        Expanded(
          child: _TableCard(
            cardKey: const ValueKey('table-card-solo'),
            title: 'Solo',
            hint: 'Contre l\'IA, sur cet appareil',
            icon: Icons.person,
            active: !online,
            style: style,
            onTap: () => onChanged(false),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _TableCard(
            cardKey: const ValueKey('table-card-online'),
            title: 'En ligne',
            hint: 'Contre un copain',
            icon: Icons.wifi,
            active: online,
            style: style,
            onTap: () => onChanged(true),
          ),
        ),
      ],
    );
  }
}

class _TableCard extends StatelessWidget {
  const _TableCard({
    required this.cardKey,
    required this.title,
    required this.hint,
    required this.icon,
    required this.active,
    required this.style,
    required this.onTap,
  });

  final Key cardKey;
  final String title;
  final String hint;
  final IconData icon;
  final bool active;
  final GameStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ink = active ? style.surface : style.outline;
    return Semantics(
      button: true,
      selected: active,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: cardKey,
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
            decoration: BoxDecoration(
              color: active ? style.felt : style.surface,
              border: Border.all(color: style.outline, width: 3),
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(color: style.outline, offset: const Offset(0, 4)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: ink),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: ink, fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
