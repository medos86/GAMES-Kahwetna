import 'package:flutter/material.dart';

import '../../../core/theme/game_style.dart';
import 'online_play_screen.dart';

/// Choix de la table : deux cartes « Solo » et « En ligne » (issue #1636).
///
/// « Solo » est le mode courant : il se lance avec le bouton du menu.
/// « En ligne » ouvre l'écran en ligne. Couleurs et contours viennent de
/// [GameStyle.current], comme le reste du style BD. [openOnline] est injectable.
class ChkobbaTableCards extends StatelessWidget {
  const ChkobbaTableCards({super.key, this.openOnline});

  final WidgetBuilder? openOnline;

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
            active: true,
            style: style,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _TableCard(
            cardKey: const ValueKey('table-card-online'),
            title: 'En ligne',
            hint: 'Contre un copain',
            icon: Icons.wifi,
            active: false,
            style: style,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: openOnline ?? (_) => const OnlinePlayScreen(),
              ),
            ),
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
    this.onTap,
  });

  final Key cardKey;
  final String title;
  final String hint;
  final IconData icon;
  final bool active;
  final GameStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = active ? style.surface : style.outline;
    return Semantics(
      button: onTap != null,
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
