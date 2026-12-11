import 'chkobba.dart';
import 'common.dart';

/// Vue d'une partie depuis l'autre place (issue #1570).
///
/// La salle garde l'état dans son repère (le créateur est [Player.player]).
/// Le joueur arrivé second voit la même partie avec les deux joueurs échangés.
/// Appliquée deux fois, la fonction rend l'état d'origine.

Player flipPlayer(Player p) => other(p);

Map<Player, V> _flipMap<V>(Map<Player, V> m) => {
      for (final entry in m.entries) flipPlayer(entry.key): entry.value,
    };

ChkobbaState flipState(ChkobbaState s) => ChkobbaState(
      targetScore: s.targetScore,
      deck: s.deck,
      hands: _flipMap(s.hands),
      table: s.table,
      won: _flipMap(s.won),
      chkobbas: _flipMap(s.chkobbas),
      scores: _flipMap(s.scores),
      lastCapturer: s.lastCapturer == null ? null : flipPlayer(s.lastCapturer!),
      turn: flipPlayer(s.turn),
      starter: flipPlayer(s.starter),
      round: s.round,
      winner: s.winner == null ? null : flipPlayer(s.winner!),
    );

ChkobbaMoveResult flipResult(ChkobbaMoveResult r) => ChkobbaMoveResult(
      state: flipState(r.state),
      captured: r.captured,
      chkobba: r.chkobba,
      haya: r.haya,
      missed: r.missed,
    );

ChkobbaRoundScore flipRoundScore(ChkobbaRoundScore r) => ChkobbaRoundScore(
      state: flipState(r.state),
      points: _flipMap(r.points),
    );
