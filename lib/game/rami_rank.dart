/// Rang final d'un joueur au Rami (1 = meilleur) : le total le plus bas gagne.
/// À égalité de total, les joueurs partagent le même rang.
int ramiRankOf(List<int> scores, int seat) {
  final mine = scores[seat];
  return 1 + scores.where((score) => score < mine).length;
}
