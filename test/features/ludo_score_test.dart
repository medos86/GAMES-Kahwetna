import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/fx/ludo_score.dart';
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
  testWidgets('affiche l avancée en pourcentage', (tester) async {
    await _pump(
      tester,
      LudoScore(
        game: _state({'red-0': 57}),
        color: LudoColor.red,
        fill: const Color(0xFFFF0000),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('25%'), findsOneWidget);
  });
}
