import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';
import 'package:kahwetne/widgets/chkobba_showcase_overlay.dart';

// #1542 : une célébration relancée doit repartir depuis le début.
void main() {
  Widget host(int trigger) => MaterialApp(
        home: Center(
          child: ChkobbaShowcaseOverlay(
            key: const ValueKey(ChkobbaShowcase.seven),
            showcase: ChkobbaShowcase.seven,
            trigger: trigger,
          ),
        ),
      );

  double opacity(WidgetTester tester) => tester
      .widget<Opacity>(find
          .descendant(
            of: find.byType(ChkobbaShowcaseOverlay),
            matching: find.byType(Opacity),
          )
          .first)
      .opacity;

  testWidgets('relancer la même célébration repart du début', (tester) async {
    await tester.pumpWidget(host(1));
    await tester.pump(const Duration(milliseconds: 800));
    expect(opacity(tester), greaterThan(0.9));

    await tester.pumpWidget(host(2));
    await tester.pump();
    expect(opacity(tester), lessThan(0.1));

    await tester.pumpAndSettle();
  });
}
