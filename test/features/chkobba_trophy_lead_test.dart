import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/chkobba/chkobba_trophy_board.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_trophies.dart';
import 'package:kahwetne/game/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _coin = ChkobbaCard(suit: Suit.deniers, rank: 2, id: 'deniers-2');

Widget _board(List<ChkobbaCard> mine) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: ChkobbaTrophyBoard(
            won: {Player.player: mine, Player.opponent: const []},
            visibleByDefault: true,
          ),
        ),
      ),
    );

// Issue #2333 : qui mène sur chaque médaillon.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => cardAnimations.value = true);

  test('#2333 : meneur = strictement plus de cartes', () {
    TrophyProgress p(int a, int b) =>
        TrophyProgress(player: a, opponent: b, need: 6, owner: null);
    expect(trophyLeader(p(0, 0)), isNull);
    expect(trophyLeader(p(2, 2)), isNull);
    expect(trophyLeader(p(3, 2)), Player.player);
    expect(trophyLeader(p(1, 2)), Player.opponent);
  });

  testWidgets('#2333 : éclat quand un camp prend l\'avantage', (tester) async {
    cardAnimations.value = true;
    await tester.pumpWidget(_board(const []));
    await tester.pumpWidget(_board(const [_coin]));
    await tester.pump(const Duration(milliseconds: 300));
    final medal = tester.state<ChkobbaTrophyMedalState>(
      find.byKey(const ValueKey('trophy:deniers')),
    );
    expect(medal.leadChanging, isTrue);
    await tester.pumpAndSettle();
    expect(medal.leadChanging, isFalse);
    expect(tester.takeException(), isNull);
  });
}
