// Forfait en Domino en ligne : annonce à celui qui reste, signal de celui qui sort.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/game/domino.dart';

class _Store implements DominoMoveStore {
  @override
  Future<void> append(DominoMoveRecord move) async {}

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) =>
      const Stream<List<DominoMoveRecord>>.empty();
}

DominoOnlineMatch _match() => DominoOnlineMatch(
      store: _Store(),
      myUid: 'alice',
      players: const ['alice', 'bob'],
      state: dominoRoundFromDeck(dominoOrderedDeck(), targetScore: 50),
    );

Future<void> _pumpScreen(WidgetTester tester, DominoOnlineMatch match) async {
  tester.view.physicalSize = const Size(1200, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(MaterialApp(
    home: DominoScreen(
      difficulty: Difficulty.moyen,
      targetScore: 50,
      mode: DominoMode.defi,
      online: match,
    ),
  ));
  await tester.pump();
}

void main() {
  testWidgets('le départ de l adversaire est annoncé', (tester) async {
    final forfeit = StreamController<String?>();
    addTearDown(forfeit.close);
    var left = 0;
    final match = _match()
      ..forfeitWinner = forfeit.stream
      ..leave = () async => left++;
    await _pumpScreen(tester, match);

    forfeit.add('alice');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('a quitté la partie'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    // La partie est déjà tranchée : pas de second signal de départ.
    expect(left, 0);
  });

  testWidgets('sortir en cours de partie prévient la salle', (tester) async {
    var left = 0;
    final match = _match()..leave = () async => left++;
    await _pumpScreen(tester, match);

    await tester.pumpWidget(const SizedBox());

    expect(left, 1);
  });
}
