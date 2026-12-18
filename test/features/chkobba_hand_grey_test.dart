import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_hand_grey.dart';

/// Issue #1872 : hors de mon tour la main est grisée, jamais transparente.
void main() {
  inactiveCardIsRecessedTest();
  testWidgets('une carte injouable est grisée sans transparence (#1872)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: chkobbaHandGrey(
          canPlay: false,
          child: const SizedBox(key: Key('card')),
        ),
      ),
    );
    expect(find.byType(ColorFiltered), findsOneWidget);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1.0);
  });

  testWidgets('une carte jouable reste intacte (#1872)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: chkobbaHandGrey(
          canPlay: true,
          child: const SizedBox(key: Key('card')),
        ),
      ),
    );
    expect(find.byType(ColorFiltered), findsNothing);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1.0);
  });
}

/// Issue #1968 : la carte inactive est mise à plat (retrait d'échelle), opaque.
void inactiveCardIsRecessedTest() {
  testWidgets('une carte injouable est mise à plat (#1968)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: chkobbaHandGrey(
          canPlay: false,
          child: const SizedBox(key: Key('card')),
        ),
      ),
    );
    expect(find.byType(Transform), findsWidgets);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 1.0);
  });
}
