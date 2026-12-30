import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/chkobba/chkobba_trophy_board.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/chkobba_trophies.dart';
import 'package:kahwetne/game/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _haya = ChkobbaCard(suit: Suit.deniers, rank: 7, id: 'deniers-7');

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );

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

  testWidgets('cinq pastilles, célébration au verrouillage', (tester) async {
    cardAnimations.value = true;
    await tester.pumpWidget(_board(const []));
    expect(find.byType(ChkobbaTrophyMedal), findsNWidgets(5));
    await tester.pumpWidget(_board(const [_haya]));
    await tester.pump(const Duration(milliseconds: 300));
    final haya = tester.state<ChkobbaTrophyMedalState>(
      find.byKey(const ValueKey('trophy:haya')),
    );
    expect(haya.celebrating, isTrue);
    await tester.pumpAndSettle();
    expect(haya.celebrating, isFalse);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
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
    expect(find.byType(ChkobbaTrophyMedal), findsNWidgets(5));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(kChkobbaTrophiesKey), isTrue);
  });

  testWidgets('#2340 : ✗ quand le point est à l\'adversaire', (tester) async {
    await tester.pumpWidget(
      _host(
        const ChkobbaTrophyBoard(
          won: {
            Player.player: [],
            Player.opponent: [_haya],
          },
          visibleByDefault: true,
        ),
      ),
    );
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsNothing);
  });

  testWidgets('#2340 : compteur Chkobba et « Les 7 » puis « Les 6 »', (
    tester,
  ) async {
    const sevens = [
      ChkobbaCard(suit: Suit.epees, rank: 7, id: 'epees-7'),
      ChkobbaCard(suit: Suit.batons, rank: 7, id: 'batons-7'),
    ];
    const others = [
      ChkobbaCard(suit: Suit.coupes, rank: 7, id: 'coupes-7'),
      _haya,
    ];
    Widget board(List<ChkobbaCard> theirs) => _host(
          ChkobbaTrophyBoard(
            won: {Player.player: sevens, Player.opponent: theirs},
            chkobbas: const {Player.player: 2, Player.opponent: 1},
            visibleByDefault: true,
          ),
        );
    await tester.pumpWidget(board(const []));
    expect(find.text('Les 7'), findsOneWidget);
    expect(find.text('2 - 1', findRichText: true), findsOneWidget);
    await tester.pumpWidget(board(others));
    await tester.pumpAndSettle();
    expect(find.text('Les 6'), findsOneWidget);
  });

  testWidgets('#2340 : aucun débordement avec un texte x2', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: Center(
              child: ChkobbaTrophyBoard(
                won: const {Player.player: [], Player.opponent: []},
                chkobbas: const {Player.player: 12, Player.opponent: 10},
                visibleByDefault: true,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('colonne verticale, bouton rond masque puis réaffiche', (
    tester,
  ) async {
    cardAnimations.value = true;
    await tester.pumpWidget(_board(const []));
    final centres = [
      for (final m in ChkobbaTrophy.values)
        tester.getCenter(find.byKey(ValueKey('trophy:${m.name}'))),
    ];
    expect(centres.map((c) => c.dx).toSet(), hasLength(1));
    expect(find.byIcon(Icons.emoji_events), findsNothing);
    final toggle = find.byKey(const ValueKey('trophy-toggle'));
    expect(tester.getCenter(toggle).dy, greaterThan(centres.last.dy));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(ChkobbaTrophyMedal), findsNothing);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.byType(ChkobbaTrophyMedal), findsNWidgets(5));
  });
}
