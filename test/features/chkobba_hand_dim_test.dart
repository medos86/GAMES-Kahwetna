// Main Chkobba hors ligne : grisée pendant le tour adverse, pleine pendant mon tour.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/chkobba/chkobba_card_face.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';
import 'package:kahwetne/game/chkobba.dart';
import 'package:kahwetne/game/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

ChkobbaCard _card(Suit suit, int rank) =>
    ChkobbaCard(suit: suit, rank: rank, id: '${suit.name}-$rank');

ChkobbaState _state({
  required Player turn,
}) =>
    ChkobbaState(
      targetScore: 11,
      deck: const [],
      hands: {
        Player.player: [_card(Suit.batons, 5)],
        Player.opponent: [_card(Suit.deniers, 2)],
      },
      table: [_card(Suit.coupes, 9)],
      won: {Player.player: const [], Player.opponent: const []},
      chkobbas: {Player.player: 0, Player.opponent: 0},
      scores: {Player.player: 0, Player.opponent: 0},
      lastCapturer: null,
      turn: turn,
      starter: turn,
      round: 1,
      winner: null,
    );

Future<void> _pump(WidgetTester tester, ChkobbaState state) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: ChkobbaScreen(
        difficulty: Difficulty.facile,
        targetScore: 11,
        initialState: state,
      ),
    ),
  );
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pump();
}

/// Opacité du Opacity qui enveloppe la carte de main [id].
double _handOpacity(WidgetTester tester, String id) {
  final card = find.byWidgetPredicate(
    (w) => w is ChkobbaCardFace && w.card.id == id,
  );
  final opacity = tester.widget<Opacity>(
    find.ancestor(of: card, matching: find.byType(Opacity)).first,
  );
  return opacity.opacity;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('main grisée et opaque pendant le tour adverse (#1872)', (
    tester,
  ) async {
    await _pump(tester, _state(turn: Player.opponent));
    expect(_handOpacity(tester, 'batons-5'), 1.0);
    expect(find.byType(ColorFiltered), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('main pleine pendant mon tour', (tester) async {
    await _pump(tester, _state(turn: Player.player));
    expect(_handOpacity(tester, 'batons-5'), 1.0);
    expect(tester.takeException(), isNull);
  });
}
