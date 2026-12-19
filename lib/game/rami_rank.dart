/// Rang final d'un joueur au Rami (1 = meilleur) : le total le plus bas gagne.
/// À égalité de total, les joueurs partagent le même rang.
int ramiRankOf(List<int> scores, int seat) {
  final mine = scores[seat];
  return 1 + scores.where((score) => score < mine).length;
}

/// Sièges triés du meilleur au moins bon (total le plus bas d'abord, à égalité l'ordre des sièges).
List<int> ramiSeatOrder(List<int> scores) {
  final seats = [for (var i = 0; i < scores.length; i++) i];
  seats.sort((a, b) {
    final c = scores[a].compareTo(scores[b]);
    return c != 0 ? c : a.compareTo(b);
  });
  return seats;
}
