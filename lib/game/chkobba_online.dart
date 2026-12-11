import 'dart:math';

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

/// Graine de la partie, tirée de la donne agréée (FNV-1a sur les identifiants, 32 bits).
/// Même paquet mélangé : même graine sur les deux appareils, sans rien échanger de plus.
int onlineRoundSeed(List<ChkobbaCard> shuffled) {
  var hash = 0x811c9dc5;
  for (final card in shuffled) {
    for (final unit in card.id.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
  }
  return hash;
}

/// Manche suivante en ligne (#1614) : donne refaite à partir de la graine de la partie
/// et du numéro de manche, dans le repère de la salle. Les scores sont gardés, le donneur alterne.
/// Deux appareils qui ont la même graine obtiennent exactement la même manche.
ChkobbaState onlineNextRound(ChkobbaState finished, int seed) {
  final rng = Random(seed * 1000003 + finished.round + 1);
  return dealRound(
    scores: finished.scores,
    starter: other(finished.starter),
    round: finished.round + 1,
    targetScore: finished.targetScore,
    random: rng.nextDouble,
  );
}
