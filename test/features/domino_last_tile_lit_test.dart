import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';

/// Issue #2249 : la dernière pierre posée est connue pour être éclairée.
void main() {
  test('lastPlacedId suit la dernière pierre posée', () {
    final c = DominoController(
      targetScore: 50,
      difficulty: Difficulty.facile,
      random: () => 0.5,
    );
    addTearDown(c.dispose);
    expect(c.lastPlacedId, isNull);
    final tile = c.playable.first;
    c.tapTile(tile);
    expect(c.lastPlacedId, tile.id);
    c.restart();
    expect(c.lastPlacedId, isNull);
  });
}
