// Sièges d'une table à plusieurs (#2360) : qui occupe chaque siège logique (celui
// du moteur) et à quelle position il s'affiche. Dart pur.

/// Qui joue à un siège.
enum SeatKind { localHuman, remoteHuman, bot }

/// Répartition des sièges vue depuis cet appareil.
///
/// Le **siège** est l'indice logique, identique sur tous les appareils : c'est
/// lui que le moteur, les scores et les coups utilisent. La **position** est la
/// place à l'écran : 0 en bas (toujours le joueur local), puis dans l'ordre du
/// jeu (à quatre : gauche, haut, droite).
class TableSeats {
  const TableSeats._(this.kinds);

  /// Partie en ligne : le joueur local est au siège [local], [humans] liste les
  /// autres humains, les sièges restants sont des bots.
  factory TableSeats.online({
    required int local,
    Set<int> humans = const {},
    int count = 4,
  }) {
    if (local < 0 || local >= count) {
      throw ArgumentError.value(local, 'local', 'siège hors de la table');
    }
    if (humans.any((seat) => seat < 0 || seat >= count)) {
      throw ArgumentError.value(humans, 'humans', 'siège hors de la table');
    }
    return TableSeats._(
      List.unmodifiable([
        for (var seat = 0; seat < count; seat++)
          if (seat == local)
            SeatKind.localHuman
          else if (humans.contains(seat))
            SeatKind.remoteHuman
          else
            SeatKind.bot,
      ]),
    );
  }

  /// Partie solo : le joueur au siège 0 contre trois bots.
  static const solo = TableSeats._(
    [SeatKind.localHuman, SeatKind.bot, SeatKind.bot, SeatKind.bot],
  );

  final List<SeatKind> kinds;

  int get count => kinds.length;

  /// Siège du joueur de cet appareil.
  int get local => kinds.indexOf(SeatKind.localHuman);

  /// Vrai pour la table solo de l'appareil, la seule dont la partie est
  /// sauvegardée. Une salle en ligne complétée par des bots n'en est pas une.
  bool get isSolo => identical(this, solo);

  bool isBot(int seat) => kinds[seat] == SeatKind.bot;

  /// Position à l'écran du siège [seat].
  int positionOf(int seat) => (seat - local) % count;

  /// Siège affiché à la position [position].
  int seatAt(int position) => (local + position) % count;

  /// Les sièges dans l'ordre des positions, le joueur local en premier.
  List<int> get fromLocal => [
        for (var position = 0; position < count; position++) seatAt(position),
      ];

  /// Range par siège une liste donnée par position (avatars, prénoms tirés).
  List<T> bySeat<T>(List<T> byPosition) => [
        for (var seat = 0; seat < count; seat++) byPosition[positionOf(seat)],
      ];
}
