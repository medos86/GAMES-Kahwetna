import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/fx/ludo_boom.dart';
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
  test('case de capture retrouvée', () {
    final before = _state({'green-0': 5});
    final after = _state({'green-0': 0});
    expect(
      ludoCaptureCells(before.tokens, after.tokens),
      [ludoTrack[trackIndex(LudoColor.green, 5)!]],
    );
    expect(ludoCaptureCells(before.tokens, before.tokens), isEmpty);
  });

  testWidgets('BOUM après le délai, puis disparaît', (tester) async {
    Widget layer(LudoState game) =>
        LudoBoomLayer(game: game, unit: 20, delayMs: 100);
    await _pump(tester, layer(_state({'green-0': 5})));
    await _pump(
      tester,
      layer(
        _state({'green-0': 0}).copyWith(
          note: const CapturedNote(LudoColor.red, [LudoColor.green]),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(Text), findsNothing);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Text), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(Text), findsNothing);
  });
}
