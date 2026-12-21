import 'package:material_ui/material_ui.dart';

import '../core/strings.dart';
import 'comic/comic_nav_pill.dart';
import 'pressable.dart';

/// En-tête commun des écrans de jeu (#242).
///
/// Pastille Menu à gauche (style BD), contenu central et emplacement à droite.
/// [center] et [trailing] sont placés tels quels dans la ligne : [center] doit donc
/// être un `Expanded` ou un `Flexible`. La position ne dépend ni du jeu ni de la langue.
class GameHeader extends StatelessWidget {
  const GameHeader({
    super.key,
    required this.onMenu,
    this.unit = 16,
    this.center,
    this.trailing,
  });

  final VoidCallback onMenu;

  /// Taille de référence du header, en dp (les autres tailles en sont proportionnelles).
  final double unit;

  /// Contenu central (ex. manche et difficulté). Un `Spacer` si absent.
  final Widget? center;

  /// Contenu à droite (ex. trophée et score cible).
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Pressable(
          semanticLabel: Strings.menuLabel,
          onTap: onMenu,
          pressedScale: 0.92,
          child: _MenuPill(unit: unit),
        ),
        center ?? const Spacer(),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Bouton Menu des jeux : pastille BD jaune, même style que le bouton Retour du menu.
class _MenuPill extends StatelessWidget {
  const _MenuPill({required this.unit});

  final double unit;

  @override
  Widget build(BuildContext context) {
    return ComicNavPill(
      label: Strings.menuLabel,
      iconSize: unit * 1.1,
      fontSize: unit * 1.1,
    );
  }
}
