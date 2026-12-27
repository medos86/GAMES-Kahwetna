import 'package:material_ui/material_ui.dart';

import '../strings.dart';

/// Données du menu, reprises de src/app/components/MainMenu.tsx.

enum Difficulty { facile, moyen, difficile }

/// Niveau IA d'un jeu pour une difficulté donnée (issue #303).
/// Les enums IA portent les mêmes noms que [Difficulty] : une seule conversion pour tous les jeux.
T aiLevelFor<T extends Enum>(Iterable<T> levels, Difficulty difficulty) =>
    levels.byName(difficulty.name);

class DifficultyOption {
  const DifficultyOption({
    required this.difficulty,
    required this.label,
    required this.detail,
    required this.icon,
    required this.activeBackground,
    required this.activeForeground,
    required this.activeShadow,
  });

  final Difficulty difficulty;
  final String label;
  final String detail;
  final IconData icon;
  final Color activeBackground;
  final Color activeForeground;
  final Color activeShadow;
}

final difficultyOptions = <DifficultyOption>[
  DifficultyOption(
    difficulty: Difficulty.facile,
    label: Strings.levelEasy,
    detail: Strings.levelEasyDetail,
    icon: Icons.wb_cloudy,
    activeBackground: Color(0xFFFFE16B),
    activeForeground: Color(0xFF513B00),
    activeShadow: Color(0xFFD99921),
  ),
  DifficultyOption(
    difficulty: Difficulty.moyen,
    label: Strings.levelMedium,
    detail: Strings.levelMediumDetail,
    icon: Icons.local_fire_department,
    activeBackground: Color(0xFFFF8A4C),
    activeForeground: Color(0xFF4D1C0A),
    activeShadow: Color(0xFFB84327),
  ),
  DifficultyOption(
    difficulty: Difficulty.difficile,
    label: Strings.levelHard,
    detail: Strings.levelHardDetail,
    icon: Icons.nightlight_round,
    activeBackground: Color(0xFF9B8CFF),
    activeForeground: Color(0xFF21195C),
    activeShadow: Color(0xFF5B43B8),
  ),
];

/// Fond du menu principal et des jeux sans photo dédiée : désert vide, sans iguanes.
const kMenuBackgroundAsset = 'assets/images/splash_background.webp';

/// Fond de l'écran d'ouverture : scène avec les iguanes.
const kSplashBackgroundAsset = 'assets/images/background.webp';

class GameEntry {
  const GameEntry({
    required this.name,
    required this.gradientFrom,
    required this.gradientTo,
    required this.edgeColor,
    required this.iconAsset,
    required this.route,
    required this.targets,
    required this.defaultTarget,
    this.available = true,
    this.backgroundAsset = kMenuBackgroundAsset,
    this.photoAsset,
  });

  final String name;

  /// Photo affichée sur l'écran de choix du niveau (avec trame de points).
  final String backgroundAsset;

  /// Photo mascotte affichée au centre du carrousel. Null : icône SVG de repli.
  final String? photoAsset;

  final Color gradientFrom;
  final Color gradientTo;
  final Color edgeColor;
  final String iconAsset;

  /// Jeu jouable. Un jeu non disponible affiche le toast « arrive bientôt » au lieu de s'ouvrir.
  final bool available;

  /// Chemin de la partie (même contrat que le web, cf. guide §1.3).
  final String route;

  /// Scores proposés ; vide pour le Ludo (pas de score cible).
  final List<int> targets;
  final int defaultTarget;

  bool get isLudo => name == 'Ludo';
}

const gameEntries = <GameEntry>[
  GameEntry(
    name: 'Chkobba',
    gradientFrom: Color(0xFFFFCF48),
    gradientTo: Color(0xFFF49A28),
    edgeColor: Color(0xFFA64A1D),
    iconAsset: 'assets/icons/game_chkobba.svg',
    route: '/game',
    targets: [11, 21],
    defaultTarget: 11,
    photoAsset: 'assets/images/mascots/chkobba.png',
    backgroundAsset: 'assets/images/game_bg/rays_chkobba.webp',
  ),
  GameEntry(
    name: 'Domino',
    gradientFrom: Color(0xFF56D5C8),
    gradientTo: Color(0xFF149E9F),
    edgeColor: Color(0xFF08706F),
    iconAsset: 'assets/icons/game_domino.svg',
    route: '/domino',
    targets: [50, 100, 200],
    defaultTarget: 50,
    photoAsset: 'assets/images/mascots/domino.png',
    backgroundAsset: 'assets/images/game_bg/rays_domino.webp',
  ),
  GameEntry(
    name: 'Belote',
    gradientFrom: Color(0xFFFF7395),
    gradientTo: Color(0xFFD83968),
    edgeColor: Color(0xFF92264C),
    iconAsset: 'assets/icons/game_belote.svg',
    route: '/coinche',
    targets: [1000, 2000],
    defaultTarget: 1000,
    photoAsset: 'assets/images/mascots/belote.png',
    backgroundAsset: 'assets/images/game_bg/rays_belote.webp',
  ),
  GameEntry(
    name: 'Ludo',
    gradientFrom: Color(0xFF8B86FF),
    gradientTo: Color(0xFF5A4ED0),
    edgeColor: Color(0xFF3D3292),
    iconAsset: 'assets/icons/game_ludo.svg',
    route: '/ludo',
    targets: [],
    defaultTarget: 11,
    photoAsset: 'assets/images/mascots/ludo.png',
    backgroundAsset: 'assets/images/game_bg/rays_ludo.webp',
  ),
  GameEntry(
    name: 'Rami',
    gradientFrom: Color(0xFF4BA9FF),
    gradientTo: Color(0xFF3266D5),
    edgeColor: Color(0xFF214597),
    iconAsset: 'assets/icons/game_rami.svg',
    route: '/rami',
    targets: [301, 401, 501, 601],
    defaultTarget: 301,
    photoAsset: 'assets/images/mascots/rami.png',
    backgroundAsset: 'assets/images/game_bg/rays_rami.webp',
  ),
];

/// Couleurs du fond de l'écran niveau (#1927) : les deux couleurs du bouton du jeu sur le menu.
List<Color> levelBackgroundColors(GameEntry game) =>
    [game.gradientFrom, game.gradientTo];

/// Difficulté mémorisée (#113) : Facile si rien ou une valeur inconnue n'est enregistrée.
Difficulty difficultyFromPrefs(String? name) => Difficulty.values.firstWhere(
      (d) => d.name == name,
      orElse: () => Difficulty.facile,
    );

/// Score cible mémorisé (#113) : repris seulement s'il fait partie des choix du jeu.
int targetFromPrefs(GameEntry game, int? saved) =>
    saved != null && game.targets.contains(saved) ? saved : game.defaultTarget;

/// Paramètres transmis à l'écran de jeu. `location` reprend le format du web.
class LaunchRequest {
  const LaunchRequest({
    required this.game,
    required this.difficulty,
    required this.target,
    required this.players,
    this.seats = 4,
    this.mode = 'automatique',
  });

  final GameEntry game;
  final Difficulty difficulty;
  final int target;
  final int players;

  /// Places Ludo au total (2 à 4).
  final int seats;

  /// Mode de la Chkobba (« automatique » ou « manuel ») ou du Domino (« aide » ou « defi »).
  final String mode;

  String get location {
    if (game.isLudo) {
      final base =
          '${game.route}?difficulty=${difficulty.name}&players=$players';
      return seats == 4 ? base : '$base&seats=$seats';
    }
    final base = '${game.route}?difficulty=${difficulty.name}&target=$target';
    if (game.name == 'Domino') return '$base&mode=$mode';
    final manual = game.name == 'Chkobba' && mode != 'automatique';
    return manual ? '$base&mode=$mode' : base;
  }
}

/// Clé de sauvegarde (SavedGameStore) de chaque jeu, par route (#219).
const savedGameKeys = <String, String>{
  '/game': 'chkobba',
  '/domino': 'domino',
  '/coinche': 'coinche',
  '/ludo': 'ludo',
  '/rami': 'rami',
};
