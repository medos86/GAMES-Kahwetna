import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/fx/ludo_ghosts.dart';
import 'package:kahwetne/game/ludo.dart';
import 'package:material_ui/material_ui.dart';

/// Pions rouges placés aux progressions données, les autres en base.
LudoState _state(Map<String, int> progress) {
  final s = newLudoGame();
  return s.copyWith(
    tokens: [
      for (final k in s.tokens)
        k.copyWith(progress: progress[k.id] ?? k.progress),
    ],
  );
}

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: SizedBox(width: 300, height: 300, child: child)),
        ),
      ),
    );

void main() {
  test('arrivée : sortie de base et avancée', () {
    final game = _state({'red-0': 5}).copyWith(dice: 6);
    final spots = ludoLandings(game, ['red-0', 'red-1']);
    final far = ludoTrack[trackIndex(LudoColor.red, 11)!];
    final start = ludoTrack[ludoStartIndex(LudoColor.red)];
    expect(spots.map((s) => (s.x, s.y)), [
      (far.col + 0.5, far.row + 0.5),
      (start.col + 0.5, start.row + 0.5),
    ]);
    expect(ludoLandings(newLudoGame(), ['red-0']), isEmpty);
  });

  testWidgets('un anneau par pion jouable', (tester) async {
    await _pump(
      tester,
      LudoGhosts(
        game: _state({'red-0': 54}).copyWith(dice: 3),
        legalIds: const ['red-0'],
        unit: 20,
        colors: const {LudoColor.red: Color(0xFFFF0000)},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ludo-ghost:0')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
