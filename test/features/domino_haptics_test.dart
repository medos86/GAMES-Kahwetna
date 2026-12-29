import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/feedback/haptics.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

// Vibrations du Domino (#2318).
void main() {
  DominoState state({
    List<PlacedTile> chain = const [],
    List<DominoTile> boneyard = const [],
    Player turn = Player.player,
    Player? roundWinner,
  }) =>
      DominoState(
        hands: const {Player.player: [], Player.opponent: []},
        boneyard: boneyard,
        chain: chain,
        leftEnd: null,
        rightEnd: null,
        scores: const {Player.player: 0, Player.opponent: 0},
        turn: turn,
        consecutivePasses: 0,
        roundWinner: roundWinner,
        matchWinner: null,
        pointsAwarded: 0,
        targetScore: 50,
        round: 1,
      );
  const placed = PlacedTile(id: '3-5', a: 3, b: 5, left: 3, right: 5);
  const tile = DominoTile(id: '1-2', a: 1, b: 2);

  test('pose et pioche du joueur', () {
    expect(dominoHaptic(state(), state(chain: [placed])), Haptic.place);
    expect(dominoHaptic(state(boneyard: [tile]), state()), Haptic.draw);
  });

  test("les coups de l'adversaire ne vibrent pas", () {
    expect(
      dominoHaptic(state(turn: Player.opponent), state(chain: [placed])),
      isNull,
    );
    expect(dominoHaptic(state(), state()), isNull);
  });

  test('fin de manche : victoire ou défaite', () {
    expect(
      dominoHaptic(state(), state(roundWinner: Player.player)),
      Haptic.win,
    );
    expect(
      dominoHaptic(state(), state(roundWinner: Player.opponent)),
      Haptic.lose,
    );
  });
}
