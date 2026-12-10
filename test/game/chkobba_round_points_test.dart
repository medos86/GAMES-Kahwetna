import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

// Points d'une manche par joueur (#1085) : somme des points marqués.
void main() {
  test('roundPointsOf additionne les points marqués par le joueur', () {
    final round = ChkobbaRoundScore(
      state: newMatch(targetScore: 11),
      points: const {
        Player.player: [RoundPoint('Carte', 1), RoundPoint('Chkobba', 1)],
        Player.opponent: [RoundPoint('Dix', 1)],
      },
    );
    expect(roundPointsOf(round, Player.player), 2);
    expect(roundPointsOf(round, Player.opponent), 1);
  });
}
