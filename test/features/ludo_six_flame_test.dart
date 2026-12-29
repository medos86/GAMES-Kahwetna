import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/fx/ludo_six_flame.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('flamme au 6, alerte au 2e', (tester) async {
    Widget app(int sixes) => MaterialApp(
          home: Center(
            child: LudoSixFlame(
              sixes: sixes,
              child: const SizedBox(width: 64, height: 64),
            ),
          ),
        );
    await tester.pumpWidget(app(0));
    expect(find.byKey(const ValueKey('ludo-flame:1')), findsNothing);
    await tester.pumpWidget(app(1));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ludo-flame:1')), findsOneWidget);
    expect(find.text('!'), findsNothing);
    await tester.pumpWidget(app(2));
    await tester.pumpAndSettle();
    expect(find.text('!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
