import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/domino_online_rules.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';

DominoState _fresh() => newDominoRound(
      targetScore: 50,
      random: () => 0.5,
    );

Player _other(Player player) =>
    player == Player.player ? Player.opponent : Player.player;

void main() {
  const rules = DominoOnlineRules();

  test('refuse un coup joué hors de son tour', () {
    final state = _fresh();
    expect(
      rules.validate(state, DominoPass(_other(state.turn))),
      "Ce n'est pas ton tour",
    );
  });

  test('refuse une pierre absente de la main', () {
    final state = _fresh();
    expect(
      rules.validate(
        state,
        DominoPlay(state.turn, 'inexistante', DominoSide.left),
      ),
      'Pierre absente de ta main',
    );
  });

  test('accepte une pioche valide et applique le coup', () {
    final state = _fresh();
    expect(rules.validate(state, DominoDraw(state.turn)), isNull);
    final after = rules.apply(state, DominoDraw(state.turn));
    expect(
      after.hands[state.turn]!.length,
      state.hands[state.turn]!.length + 1,
    );
  });

  test('la partie est finie quand un joueur atteint le score cible', () {
    final state = newDominoRound(
      targetScore: 50,
      scores: {Player.player: 49, Player.opponent: 0},
      random: () => 0.5,
    );
    expect(rules.isOver(state), isFalse);
    expect(rules.isOver(state.copyWith(matchWinner: Player.player)), isTrue);
  });
}
