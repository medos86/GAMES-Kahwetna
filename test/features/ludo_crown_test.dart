import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/fx/ludo_crown.dart';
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
  test('meneur unique seulement', () {
    expect(ludoLeader(newLudoGame()), isNull);
    expect(ludoLeader(_state({'red-0': 10})), LudoColor.red);
    expect(ludoLeader(_state({'red-0': 10, 'green-0': 10})), isNull);
  });

  testWidgets('couronne affichée pour le meneur', (tester) async {
    await _pump(tester, const LudoCrowned(crowned: true, child: SizedBox()));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ludo-crown')), findsOneWidget);
    await _pump(tester, const LudoCrowned(crowned: false, child: SizedBox()));
    expect(find.byKey(const ValueKey('ludo-crown')), findsNothing);
  });
}
