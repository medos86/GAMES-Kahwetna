import 'package:material_ui/material_ui.dart';

import '../../core/theme/comic_palette.dart';
import '../settings/profile_section.dart';

/// Feuille Profil du menu principal (#2184) : avatar et pseudo dans une feuille
/// du bas, sans quitter l'accueil. Réutilise [ProfileSection] tel quel.
Future<void> showProfileSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ComicPalette.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetContext) => Padding(
      // Remonte avec le clavier pour que le champ pseudo reste visible.
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      // Material (package material_ui) : ancêtre requis par le TextField du pseudo.
      child: Material(
        color: ComicPalette.paper,
        child: Container(
          key: const ValueKey('profile-sheet'),
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: ComicPalette.ink, width: 3),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: const SafeArea(
            top: false,
            child: ProfileSection(),
          ),
        ),
      ),
    ),
  );
}
