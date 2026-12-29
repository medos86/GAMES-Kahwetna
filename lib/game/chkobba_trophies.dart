// Course aux trophées de la manche (#2296) : calcul pur à partir des cartes gagnées.
import 'chkobba.dart';
import 'common.dart';

enum ChkobbaTrophy { cards, deniers, bermila, haya, chkobba }

/// État d'un trophée : avancée de chaque joueur, objectif, et gagnant assuré.
class TrophyProgress {
  const TrophyProgress({
    required this.player,
    required this.opponent,
    required this.need,
    this.owner,
    this.sixes = false,
  });

  final int player;
  final int opponent;

  /// Nombre qui assure le point.
  final int need;

  /// Joueur à qui le point est assuré ; null tant que rien n'est joué.
  final Player? owner;

  /// Bermila départagée par les 6 (les 7 sont à 2 partout).
  final bool sixes;

  int of(Player p) => p == Player.player ? player : opponent;

  /// Toutes les cartes du point sont prises à égalité : personne ne marque.
  bool get draw => need > 1 && player == opponent && player == need - 1;

  /// À une prise d'assurer le point (hors Haya, qui n'a qu'une carte).
  bool get near =>
      owner == null && need > 1 && (player == need - 1 || opponent == need - 1);
}

TrophyProgress trophyProgress(
  ChkobbaTrophy trophy,
  Map<Player, List<ChkobbaCard>> won, {
  Map<Player, int> chkobbas = const {},
}) {
  int count(Player p, bool Function(ChkobbaCard) test) =>
      (won[p] ?? const <ChkobbaCard>[]).where(test).length;

  TrophyProgress build(
    bool Function(ChkobbaCard) test,
    int need, {
    bool sixes = false,
  }) {
    final a = count(Player.player, test);
    final b = count(Player.opponent, test);
    return TrophyProgress(
      player: a,
      opponent: b,
      need: need,
      sixes: sixes,
      owner: a >= need
          ? Player.player
          : b >= need
              ? Player.opponent
              : null,
    );
  }

  switch (trophy) {
    case ChkobbaTrophy.cards:
      return build((_) => true, 21);
    case ChkobbaTrophy.deniers:
      return build((c) => c.suit == Suit.deniers, 6);
    case ChkobbaTrophy.bermila:
      final sevens = build((c) => c.rank == 7, 3);
      return sevens.player == 2 && sevens.opponent == 2
          ? build((c) => c.rank == 6, 3, sixes: true)
          : sevens;
    case ChkobbaTrophy.haya:
      return build((c) => c.isHaya, 1);
    case ChkobbaTrophy.chkobba:
      // Chaque chkobba vaut un point : un compteur, jamais verrouillé.
      return TrophyProgress(
        player: chkobbas[Player.player] ?? 0,
        opponent: chkobbas[Player.opponent] ?? 0,
        need: 0,
      );
  }
}
