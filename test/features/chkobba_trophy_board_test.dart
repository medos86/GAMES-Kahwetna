import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/chkobba/chkobba_trophy_board.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _haya = ChkobbaCard(suit: Suit.deniers, rank: 7, id: 'deniers-7');

Widget _board(List<ChkobbaCard> mine, {bool visible = true}) => MaterialApp(
      home: Scaffold(
        body: Center(
          child: ChkobbaTrophyBoard(
            won: {Player.player: mine, Player.opponent: const []},
            visibleByDefault: visible,
          ),
        ),
      ),
    );

// Issue #2296 : les médaillons, leur célébration et leur masquage.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => cardAnimations.value = true);

  testWidgets('quatre médaillons, célébration au verrouillage', (tester) async {
    cardAnimations.value = true;
    await tester.pumpWidget(_board(const []));
    expect(find.byType(ChkobbaTrophyMedal), findsNWidgets(4));
    await tester.pumpWidget(_board(const [_haya]));
    await tester.pump(const Duration(milliseconds: 300));
    final haya = tester.state<ChkobbaTrophyMedalState>(
      find.byKey(const ValueKey('trophy:haya')),
    );
    expect(haya.celebrating, isTrue);
    await tester.pumpAndSettle();
    expect(haya.celebrating, isFalse);
    expect(find.text('✓'), findsOneWidget);
  });

  testWidgets('animations coupées : aucun effet', (tester) async {
    cardAnimations.value = false;
    await tester.pumpWidget(_board(const []));
    await tester.pumpWidget(_board(const [_haya]));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('masqués par défaut, un tap les affiche et le choix reste', (
    tester,
  ) async {
    await tester.pumpWidget(_board(const [], visible: false));
    expect(find.byType(ChkobbaTrophyMedal), findsNothing);
    await tester.tap(find.byKey(const ValueKey('trophy-toggle')));
    await tester.pumpAndSettle();
    expect(find.byType(ChkobbaTrophyMedal), findsNWidgets(4));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kChkobbaTrophiesKey), isTrue);
  });
}
