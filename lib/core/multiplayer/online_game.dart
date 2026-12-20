/// Décrit un jeu jouable en ligne. Ajouter un jeu en ligne = ajouter une entrée ici (#2043).
class OnlineGame {
  const OnlineGame({
    required this.id,
    required this.name,
    required this.frenchLabel,
    required this.arabicLabel,
    required this.playerCount,
  });

  /// Identifiant stable, utilisable dans les données de salle.
  final String id;

  /// Nom technique, ex. 'Chkobba'.
  final String name;

  /// Libellé français dans une phrase, avec son article, ex. 'la Chkobba'.
  final String frenchLabel;

  /// Libellé arabe dans une phrase, ex. 'الشكوبة'.
  final String arabicLabel;

  /// Nombre de joueurs par salle.
  final int playerCount;
}

const OnlineGame chkobbaGame = OnlineGame(
  id: 'chkobba',
  name: 'Chkobba',
  frenchLabel: 'la Chkobba',
  arabicLabel: 'الشكوبة',
  playerCount: 2,
);

const OnlineGame dominoGame = OnlineGame(
  id: 'domino',
  name: 'Domino',
  frenchLabel: 'le Domino',
  arabicLabel: 'الدومينو',
  playerCount: 2,
);

/// Registre des jeux en ligne.
const List<OnlineGame> onlineGames = [chkobbaGame, dominoGame];

/// Renvoie le jeu d'identifiant [id], ou null s'il n'est pas en ligne.
OnlineGame? onlineGameById(String id) {
  for (final game in onlineGames) {
    if (game.id == id) return game;
  }
  return null;
}
