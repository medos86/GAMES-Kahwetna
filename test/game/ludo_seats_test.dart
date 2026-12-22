// Places variables au Ludo (2 à 4 couleurs présentes) : moteur et sauvegarde.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/ludo.dart';

void main() {
  test('deux places : seuls leurs pions existent', () {
    final game = newLudoGame(LudoColor.blue, [LudoColor.blue, LudoColor.red]);
    final colors = game.tokens.map((t) => t.color).toSet();
    expect(colors, {LudoColor.blue, LudoColor.red});
    expect(game.tokens.length, 8);
    expect(game.seats, [LudoColor.blue, LudoColor.red]);
  });

  test('départ sur une couleur absente : repli sur la première place', () {
    final game = newLudoGame(LudoColor.yellow, [LudoColor.blue, LudoColor.red]);
    expect(game.turn, LudoColor.blue);
  });

  test('sans places : les 4 couleurs, comme avant', () {
    final game = newLudoGame();
    expect(game.seats, LudoColor.values);
    expect(game.tokens.length, 16);
  });

  test('fin de partie immédiate : classement des seules places', () {
    final game = newLudoGame(LudoColor.blue, [LudoColor.blue, LudoColor.green]);
    final ended = endLudoGameNow(game);
    expect(ended.rankings.toSet(), {LudoColor.blue, LudoColor.green});
    expect(ended.rankings.length, 2);
    expect(ended.phase, LudoPhase.end);
  });

  test('sauvegarde : les places font l’aller-retour JSON', () {
    final game = newLudoGame(LudoColor.blue, [
      LudoColor.blue,
      LudoColor.yellow,
      LudoColor.red,
    ]);
    final back = LudoState.fromJson(game.toJson());
    expect(back.seats, game.seats);
  });

  test('ancienne sauvegarde sans places : 4 couleurs', () {
    final json = newLudoGame().toJson()..remove('seats');
    expect(LudoState.fromJson(json).seats, LudoColor.values);
  });
}
