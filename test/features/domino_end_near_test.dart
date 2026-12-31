// Domino (#2371) : aucun contour rouge autour des mains, même avec 1 ou 2 pierres.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/multiplayer/domino_move_sync.dart';
import 'package:kahwetne/core/theme/comic_palette.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/domino.dart';
import 'package:material_ui/material_ui.dart';

class _Store implements DominoMoveStore {
  @override
  Future<void> append(DominoMoveRecord move) async {}

  @override
  Stream<List<DominoMoveRecord>> watchMovesFrom(int index) =>
      const Stream<List<DominoMoveRecord>>.empty();
}

void main() {
  for (final count in [1, 2]) {
    testWidgets('#2371 : pas de contour rouge avec $count pierre(s)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final round = dominoRoundFromDeck(dominoOrderedDeck(), targetScore: 50);
      final state = round.copyWith(
        hands: {
          for (final p in Player.values)
            p: round.hands[p]!.take(count).toList(),
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DominoScreen(
            difficulty: Difficulty.moyen,
            targetScore: 50,
            online: DominoOnlineMatch(
              store: _Store(),
              myUid: 'alice',
              players: const ['alice', 'bob'],
              state: state,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final redFrames = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .where((d) {
        final border = d.border;
        return border is Border &&
            border.top.color.withValues(alpha: 1) == ComicPalette.red;
      });
      expect(redFrames, isEmpty);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
