// Simulation de parties Domino pour mesurer les niveaux IA (issue #1862).
// Partagé par la calibration nocturne (calibration/domino_win_rate_test.dart) et les garde-fous.
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';
import 'package:kahwetne/game/domino_ai.dart';

const int dominoSimTargetScore = 50;

/// Générateur pseudo-aléatoire à graine fixe (congruentiel linéaire).
RandomDouble _seeded(int seed) {
  var s = seed;
  return () {
    s = (s * 1103515245 + 12345) & 0x7fffffff;
    return s / 0x80000000;
  };
}

/// Coup du siège [seat] selon [level]. [chooseOpponentMove] ne décide que pour l'adversaire :
/// pour le joueur, on inverse les mains et les scores pour que l'IA se voie comme adversaire.
DominoAiMove _aiMove(
  DominoState s,
  Player seat,
  AiLevel level,
  RandomDouble rnd,
) {
  if (seat == Player.opponent) {
    return chooseOpponentMove(s, level: level, random: rnd);
  }
  final mirrored = s.copyWith(
    hands: {
      Player.player: s.hands[Player.opponent]!,
      Player.opponent: s.hands[Player.player]!,
    },
    scores: {
      Player.player: s.scores[Player.opponent]!,
      Player.opponent: s.scores[Player.player]!,
    },
    turn: Player.opponent,
  );
  return chooseOpponentMove(mirrored, level: level, random: rnd);
}

/// Joue une partie complète. [levelSeat] joue au niveau [level], l'autre siège au niveau moyen.
/// Retourne le vainqueur de la partie.
Player playDominoGame(AiLevel level, Player levelSeat, int seed) {
  final rnd = _seeded(seed);
  var starter = Player.player;
  var state = newDominoRound(
    targetScore: dominoSimTargetScore,
    starter: starter,
    random: rnd,
  );
  var steps = 0;
  while (state.matchWinner == null) {
    if (++steps > 20000) {
      throw StateError('partie non terminée (graine $seed)');
    }
    if (state.roundWinner != null) {
      starter = other(starter);
      state = newDominoRound(
        targetScore: dominoSimTargetScore,
        scores: state.scores,
        round: state.round + 1,
        starter: starter,
        random: rnd,
        roundHistory: state.roundHistory,
      );
      continue;
    }

    final who = state.turn;
    final seatLevel = who == levelSeat ? level : AiLevel.moyen;
    final move = _aiMove(state, who, seatLevel, rnd);
    switch (move.action) {
      case DominoAction.play:
        state = playDomino(state, who, move.tile!.id, move.side!);
      case DominoAction.draw:
        state = drawDomino(state, who);
      case DominoAction.pass:
        state = passDomino(state, who);
    }
  }
  return state.matchWinner!;
}

/// Taux de victoire de [level] contre le niveau moyen, places alternées une partie sur deux.
double dominoWinRate(AiLevel level, {required int games}) {
  var wins = 0;
  for (var i = 0; i < games; i++) {
    final levelSeat = i.isEven ? Player.opponent : Player.player;
    if (playDominoGame(level, levelSeat, i + 1) == levelSeat) wins++;
  }
  return wins / games;
}
