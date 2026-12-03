import 'dart:math' as math;

import '../../game/common.dart';
import '../../game/domino.dart';

/// Bilan d'une manche Domino : comment elle s'est finie et où en est chaque joueur.
/// Fonctions pures, sans widget, pour être testées seules.
class DominoRoundStats {
  const DominoRoundStats(this.state);

  final DominoState state;

  /// Vrai quand un joueur a posé sa dernière pierre (pas de blocage).
  bool get endedByDomino =>
      state.roundWinner != null && state.consecutivePasses < 2;

  /// Vrai quand la manche s'est bloquée (deux passes d'affilée).
  bool get endedByBlock => state.roundWinner != null && !endedByDomino;

  /// Nombre de pierres restant en main.
  int tilesLeft(Player player) => state.hands[player]!.length;

  /// Total des points restant en main (le perdant du blocage les marque).
  int pipsLeft(Player player) =>
      state.hands[player]!.fold(0, (sum, tile) => sum + tile.a + tile.b);

  /// Progression 0..1 vers l'objectif de la partie.
  double progress(Player player) {
    if (state.targetScore <= 0) return 0;
    return (state.scores[player]! / state.targetScore).clamp(0.0, 1.0);
  }

  /// Points qui manquent encore pour atteindre l'objectif (jamais négatif).
  int remaining(Player player) =>
      math.max(0, state.targetScore - state.scores[player]!);
}
