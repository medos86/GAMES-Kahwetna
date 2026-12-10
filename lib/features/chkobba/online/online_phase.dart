import '../../../game/chkobba.dart';
import '../../../game/common.dart';

/// Ce que l'écran de jeu en ligne affiche (issue #1348).
enum OnlinePhase {
  connecting,
  waitingOpponent,
  yourTurn,
  opponentTurn,
  finished,
  started,
}

/// Phase déduite de l'état de la partie. Sans adversaire, ou sans état, on attend.
OnlinePhase onlinePhaseOf({
  required bool opponentJoined,
  required ChkobbaState? state,
  required Player me,
}) {
  if (!opponentJoined || state == null) return OnlinePhase.waitingOpponent;
  if (state.winner != null) return OnlinePhase.finished;
  return state.turn == me ? OnlinePhase.yourTurn : OnlinePhase.opponentTurn;
}
