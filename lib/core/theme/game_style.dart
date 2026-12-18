import 'package:material_ui/material_ui.dart';

/// INTERRUPTEUR ESTHÉTIQUE
/// true  : style cartoon tunisien (tapis rouge BD, sans zellige, fond village, bannières magenta et jaune).
/// false : style d'origine du jeu React (tapis émeraude, cadre brun, fond bois, bannières jaune-orange et sky-indigo).
/// Réglé sur `true` : palette A (violet-magenta, issue #64). Pour revenir au style React : `false`.
const bool kCartoonStyle = true;

/// INTERRUPTEUR THÈME BD (issue #93)
/// true  : thème BD (papier, encre noire, boutons jaunes) appliqué à l'application (lib/core/theme/comic_theme.dart).
/// false : thème actuel (fond sombre). Réglé sur `false` tant que les écrans BD ne sont pas faits (#96, #97).
/// Quand `true`, ce thème remplace le `ThemeData` de `main.dart`.
const bool kComicStyle = false;

/// THÈME BD DU MENU (issue #96)
/// true : le menu principal prend le style BD (cases sombres à contour papier, titre en Bangers).
/// Indépendant de `kComicStyle` : les jeux restent en style cartoon tant que #97 n'est pas fait.
/// À supprimer quand #97 sera fusionné.
const bool kComicMenu = true;

/// THÈME BD DU CHKOBBA (issue #97)
/// true : la bannière « Chkobba ! » devient un éclat BD (ActionBurst) qui rebondit quand la table se vide.
/// Les règles et la donne ne changent pas. Indépendant de `kComicStyle`.
const bool kComicChkobba = true;

/// THÈME BD DU DOMINO (issue #97) : bouton « Menu » en case BD. Règles inchangées.
const bool kComicDomino = true;

/// THÈME BD DE LA COINCHE (issue #97) : bouton « Menu » en case BD.
const bool kComicCoinche = true;

class GameStyle {
  const GameStyle({
    required this.felt,
    required this.frame,
    required this.zellige,
    required this.zelligeAccent,
    required this.outline,
    required this.showZellige,
    required this.villageBackground,
    required this.chkobbaGradient,
    required this.ayaGradient,
    required this.surface,
    required this.accent,
    required this.levelGradient,
    required this.inviteGradient,
  });

  final Color felt;
  final Color frame;
  final Color zellige;
  final Color zelligeAccent;
  final Color outline;
  final bool showZellige;

  /// true : fond village (style cartoon). false : fond bois du jeu React.
  final bool villageBackground;

  /// Dégradés des bannières « Chkobba ! » et « 7AYA ! ».
  final List<Color> chkobbaGradient;
  final List<Color> ayaGradient;

  /// Fond clair des écrans en ligne (papier) et champs de saisie.
  final Color surface;

  /// Accent secondaire (bleu tunisien) : focus des champs.
  final Color accent;

  /// Fond de l'écran « Niveau et score » : dégradé de haut en bas (#1869).
  final List<Color> levelGradient;

  /// Fond du bandeau « DÉFI ! » (invitation reçue) : vert iguane, du plus foncé
  /// en haut au plus clair en bas. Le papier reste lisible sur les deux teintes
  /// (contraste WCAG ≥ 4,5 : voir invite_banner_test.dart).
  final List<Color> inviteGradient;

  // Palette A (issue #64, révisée #311 et #324) : tapis rouge BD comics, sans zellige, cadre noir, bannières jaune-orange et rose-jaune.
  static const cartoon = GameStyle(
    felt: Color(0xFFE63946),
    frame: Color(0xFF000000),
    zellige: Color(0xFFFFE16B),
    zelligeAccent: Color(0xFFFFFFFF),
    outline: Color(0xFF000000),
    showZellige: false,
    villageBackground: true,
    chkobbaGradient: [Color(0xFFFFE14D), Color(0xFFFF8A2B)],
    ayaGradient: [Color(0xFFFF4F9A), Color(0xFFFFE14D)],
    surface: Color(0xFFFFF8E7),
    accent: Color(0xFF1676D2),
    levelGradient: [Color(0xFF2BB8EA), Color(0xFF1676D2)],
    inviteGradient: [Color(0xFF1B6A3D), Color(0xFF24804A)],
  );

  // Valeurs d'origine (React) : emerald-500, cadre brun, yellow-300 → orange-500, sky-300 → indigo-600.
  static const original = GameStyle(
    felt: Color(0xFF10B981),
    frame: Color(0xFF4A2A10),
    zellige: Color(0xFF4A2A10),
    zelligeAccent: Color(0xFF4A2A10),
    outline: Color(0xFF000000),
    showZellige: false,
    villageBackground: false,
    chkobbaGradient: [Color(0xFFFDE047), Color(0xFFF97316)],
    ayaGradient: [Color(0xFF7DD3FC), Color(0xFF4F46E5)],
    surface: Color(0xFFFFF8E7),
    accent: Color(0xFF1676D2),
    levelGradient: [Color(0xFF2BB8EA), Color(0xFF1676D2)],
    inviteGradient: [Color(0xFF1B6A3D), Color(0xFF24804A)],
  );

  static GameStyle get current => kCartoonStyle ? cartoon : original;
}
