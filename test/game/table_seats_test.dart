// Rotation des sièges d'une table (#2360).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_seats.dart';
import 'package:kahwetne/game/coinche.dart';
import 'package:kahwetne/game/table_seats.dart';

void main() {
  test('solo : joueur au siège 0, trois bots, positions = sièges', () {
    const table = TableSeats.solo;
    expect(table.local, 0);
    expect(table.isSolo, isTrue);
    expect([for (var s = 0; s < 4; s++) table.positionOf(s)], [0, 1, 2, 3]);
    expect([
      for (var s = 0; s < 4; s++) table.isBot(s)
    ], [
      false,
      true,
      true,
      true,
    ]);
  });

  test('depuis chaque siège, le joueur local est en bas', () {
    for (var local = 0; local < 4; local++) {
      final table = TableSeats.online(local: local);
      expect(table.local, local);
      expect(table.positionOf(local), 0);
      expect(table.fromLocal.first, local);
      expect(table.fromLocal.toSet(), {0, 1, 2, 3});
      // Le joueur suivant est toujours à gauche.
      expect(table.positionOf((local + 1) % 4), 1);
      for (var seat = 0; seat < 4; seat++) {
        expect(table.seatAt(table.positionOf(seat)), seat);
      }
    }
  });

  test('humains distants et bots', () {
    final table = TableSeats.online(local: 2, humans: {0});
    expect(table.kinds, [
      SeatKind.remoteHuman,
      SeatKind.bot,
      SeatKind.localHuman,
      SeatKind.bot,
    ]);
    // Une salle en ligne n'est jamais la table solo, même sans autre humain.
    expect(table.isSolo, isFalse);
    expect(TableSeats.online(local: 0).isSolo, isFalse);
  });

  test('un siège hors de la table est refusé', () {
    expect(() => TableSeats.online(local: 4), throwsArgumentError);
    expect(() => TableSeats.online(local: -1), throwsArgumentError);
    expect(
      () => TableSeats.online(local: 0, humans: {7}),
      throwsArgumentError,
    );
  });

  test('bySeat range par siège une liste donnée par position', () {
    final table = TableSeats.online(local: 1);
    final bySeat = table.bySeat(['moi', 'gauche', 'haut', 'droite']);
    expect(bySeat, ['droite', 'moi', 'gauche', 'haut']);
  });

  test('Coinche : le partenaire est toujours en face', () {
    for (var local = 0; local < 4; local++) {
      final table = TableSeats.online(local: local);
      final partner = table.seatOnScreen(Seat.north);
      expect(teamOf(partner), table.myTeam);
      expect(teamOf(table.seatOnScreen(Seat.west)), table.theirTeam);
      expect(teamOf(table.seatOnScreen(Seat.east)), table.theirTeam);
      expect(table.screenSeat(table.me), Seat.south);
    }
  });
}
