import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';
import 'package:kahwetne/widgets/chkobba_showcase_overlay.dart';

Widget host(ChkobbaShowcase showcase) => MaterialApp(
      home: Scaffold(
        body: Stack(
          alignment: Alignment.center,
          children: [ChkobbaShowcaseOverlay(showcase: showcase)],
        ),
      ),
    );

void main() {
  test('chaque célébration pointe vers son WebP transparent', () {
    expect(
      ChkobbaShowcaseOverlay.assetFor(ChkobbaShowcase.chkobba),
      'assets/images/chkobba_reactions/chkobba_logo.webp',
    );
    expect(
      ChkobbaShowcaseOverlay.assetFor(ChkobbaShowcase.seven),
      'assets/images/chkobba_reactions/lizard_seven.webp',
    );
  });

  for (final showcase in ChkobbaShowcase.values) {
    testWidgets('${showcase.name} : affichée, non bloquante, sans erreur', (
      tester,
    ) async {
      await tester.pumpWidget(host(showcase));
      await tester.pump(ChkobbaShowcaseOverlay.enterDuration);

      final images = tester.widgetList<Image>(find.byType(Image));
      expect(images, isNotEmpty);
      expect(
        find.descendant(
          of: find.byType(ChkobbaShowcaseOverlay),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
