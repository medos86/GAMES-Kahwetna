import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/ludo/fx/ludo_score_pop.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget app(int cells) => MaterialApp(home: LudoScorePop(cells: cells));

  testWidgets('gain puis perte, puis disparition', (tester) async {
    await tester.pumpWidget(app(0));
    expect(find.byType(Text), findsNothing);
    await tester.pumpWidget(app(6));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('+6'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.pumpWidget(app(1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('−5'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(Text), findsNothing);
  });
}
