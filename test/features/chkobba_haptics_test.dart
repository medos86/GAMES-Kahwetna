import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/feedback/haptics.dart';
import 'package:kahwetne/features/chkobba/chkobba_board_logic.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';

// Vibrations de la Chkobba (#2319).
void main() {
  const card = ChkobbaCard(suit: Suit.batons, rank: 1, id: 'batons-1');
  final state = ChkobbaState(
    targetScore: 11,
    deck: const [],
    hands: {
      Player.player: [card],
      Player.opponent: [
        const ChkobbaCard(suit: Suit.deniers, rank: 2, id: 'deniers-2'),
      ],
    },
    table: const [ChkobbaCard(suit: Suit.coupes, rank: 9, id: 'coupes-9')],
    won: {Player.player: [], Player.opponent: []},
    chkobbas: {Player.player: 0, Player.opponent: 0},
    scores: {Player.player: 0, Player.opponent: 0},
    lastCapturer: null,
    turn: Player.player,
    starter: Player.player,
    round: 1,
    winner: null,
  );

  test('pose, prise ratée et coups adverses', () {
    ChkobbaMoveResult result({
      List<ChkobbaCard> captured = const [],
      bool missed = false,
    }) =>
        ChkobbaMoveResult(
          state: state,
          captured: captured,
          chkobba: false,
          haya: false,
          missed: missed,
        );
    expect(chkobbaMoveHaptic(Player.player, result()), Haptic.place);
    expect(chkobbaMoveHaptic(Player.player, result(captured: [card])), isNull);
    expect(
      chkobbaMoveHaptic(Player.player, result(missed: true)),
      Haptic.invalid,
    );
    expect(chkobbaMoveHaptic(Player.opponent, result()), isNull);
  });

  test('jouer une carte vibre', () {
    final played = <Impulse>[];
    GameHaptics.impact = (impulse) async => played.add(impulse);
    addTearDown(() => GameHaptics.impact = GameHaptics.systemImpact);
    final c = ChkobbaController(
      targetScore: 11,
      level: AiLevel.facile,
      initialState: state,
    );
    c.tapPlayerCard('batons-1');
    expect(played, [Impulse.light]);
    c.dispose();
  });
}
