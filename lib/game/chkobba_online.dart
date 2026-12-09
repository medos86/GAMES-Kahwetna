import 'chkobba.dart';
import 'common.dart';

/// Place d'un joueur de la salle : le premier arrivé joue [Player.player],
/// l'autre [Player.opponent]. Les deux appareils voient donc le même état (issue #1559).
/// Renvoie null si l'identifiant n'est pas dans la salle.
Player? seatOf(List<String> players, String uid) {
  final index = players.indexOf(uid);
  if (index < 0) return null;
  return index == 0 ? Player.player : Player.opponent;
}

/// Premier état d'une partie en ligne, à partir du paquet mélangé par la donne.
ChkobbaState onlineStartState(
  List<ChkobbaCard> shuffled, {
  int targetScore = chkobbaDefaultTarget,
}) {
  return stateFromDeck(
    shuffled,
    scores: {Player.player: 0, Player.opponent: 0},
    starter: Player.player,
    round: 1,
    targetScore: targetScore,
  );
}
