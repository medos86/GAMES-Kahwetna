import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/fx/ludo_danger.dart';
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
  test('menacé à 1-6 cases hors case sûre', () {
    // Vert 1 = case 14 ; rouge 17 = case 17 : 3 cases devant le vert.
    final game = _state({'green-0': 1, 'red-0': 17});
    final red = game.tokens.firstWhere((k) => k.id == 'red-0');
    final green = game.tokens.firstWhere((k) => k.id == 'green-0');
    expect(ludoInDanger(game, red), isTrue);
    expect(ludoInDanger(game, green), isFalse);
    final far = _state({'green-0': 1, 'red-0': 30});
    expect(
      ludoInDanger(far, far.tokens.firstWhere((k) => k.id == 'red-0')),
      isFalse,
    );
  });

  testWidgets('alerte sur les seuls pions surveillés', (tester) async {
    await _pump(
      tester,
      LudoDanger(
        game: _state({'green-0': 1, 'red-0': 17}),
        watched: const [LudoColor.red],
        unit: 20,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ludo-danger:red-0')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
