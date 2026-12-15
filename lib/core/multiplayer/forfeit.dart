/// Forfait quand un joueur se déconnecte d'une partie en ligne à 2 joueurs.
///
/// Règle : si l'adversaire passe hors-ligne, le joueur encore connecté gagne
/// par forfait. La logique est pure (sans Firebase) pour être testée seule ;
/// la présence réelle (RTDB `onDisconnect` + Cloud Function) la nourrit.

/// Présence d'un joueur, telle que connue de cet appareil.
enum PresenceState { online, offline }

/// Issue d'une partie terminée par forfait.
class ForfeitOutcome {
  const ForfeitOutcome({required this.winnerUid, required this.loserUid});

  /// Joueur présent, déclaré vainqueur.
  final String winnerUid;

  /// Joueur déconnecté.
  final String loserUid;

  /// Message affiché au joueur resté connecté.
  String get message =>
      'L\'autre joueur s\'est déconnecté, tu gagnes par forfait.';
}

/// Issue par forfait si l'adversaire de [myUid] est hors-ligne, sinon null.
///
/// [opponentUid] est l'autre joueur de la salle. Null si la partie n'est pas à
/// deux joueurs connus, ou si l'adversaire est encore en ligne.
ForfeitOutcome? forfeitIfOpponentLeft({
  required String myUid,
  required String opponentUid,
  required PresenceState opponentPresence,
  required bool gameOver,
}) {
  if (gameOver) return null;
  if (myUid == opponentUid) return null;
  if (opponentPresence != PresenceState.offline) return null;
  return ForfeitOutcome(winnerUid: myUid, loserUid: opponentUid);
}

/// Faut-il marquer le joueur hors-ligne en quittant l'écran (#1838) ?
///
/// Oui tant que la partie n'est pas finie : sortir en cours de partie doit
/// déclencher le forfait côté adversaire. Une partie terminée ne donne rien.
bool shouldLeaveForfeit({required bool gameOver}) => !gameOver;
