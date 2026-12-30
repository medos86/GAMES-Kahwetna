// La table vue par la Coinche (#2360) : sièges logiques, positions et équipes.
import '../../game/coinche.dart';
import '../../game/table_seats.dart';

/// Équipe adverse de [team].
Team coincheOtherTeam(Team team) => team == Team.ns ? Team.ew : Team.ns;

extension CoincheTableSeats on TableSeats {
  /// Siège du joueur local.
  Seat get me => Seat.values[local];

  /// Équipe du joueur local : lui et le siège d'en face.
  Team get myTeam => teamOf(me);

  Team get theirTeam => coincheOtherTeam(myTeam);

  /// Position à l'écran du siège [seat], exprimée comme un siège solo
  /// (sud = en bas, ouest = à gauche, etc.).
  Seat screenSeat(Seat seat) => Seat.values[positionOf(seat.index)];

  /// Siège logique affiché à la position [screen].
  Seat seatOnScreen(Seat screen) => Seat.values[seatAt(screen.index)];
}
