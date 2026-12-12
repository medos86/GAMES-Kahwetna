import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_controller.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';
import 'package:kahwetne/widgets/chkobba_showcase_overlay.dart';

Widget host(ChkobbaShowcase showcase) => MaterialApp(
      home: Scaffold(
        body: Stack(
          alignment: Alignment.center,
          children: [
            ChkobbaShowcaseOverlay(
              showcase: showcase,
              lifetime: showcase.lifetime,
            ),
          ],
        ),
      ),
    );

/// Opacité de la célébration (premier [Opacity] de l'overlay : le cycle d'animation).
double opacityOf(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .descendant(
            of: find.byType(ChkobbaShowcaseOverlay),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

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
    expect(
      ChkobbaShowcaseOverlay.assetFor(ChkobbaShowcase.missed),
      'assets/images/chkobba_reactions/lizard_missed.webp',
    );
    final missedFile = ChkobbaShowcaseOverlay.assetFor(ChkobbaShowcase.missed);
    expect(File(missedFile).existsSync(), isTrue);
  });

  test('durée de vie : overlay et contrôleur alignés (#1204)', () {
    expect(
      ChkobbaShowcaseOverlay.defaultLifetime,
      ChkobbaController.showcaseDuration,
    );
    expect(
      ChkobbaShowcaseOverlay.enterDuration +
          ChkobbaShowcaseOverlay.exitDuration,
      lessThan(ChkobbaShowcaseOverlay.defaultLifetime),
    );
    expect(
      ChkobbaShowcaseOverlay.defaultLifetime,
      showcaseAnimationDuration + showcaseExitDuration,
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

    testWidgets('${showcase.name} : entrée puis sortie (#1204)', (
      tester,
    ) async {
      await tester.pumpWidget(host(showcase));

      // Pendant le maintien (animation entière) : pleinement visible.
      await tester.pump(const Duration(milliseconds: 2000));
      expect(opacityOf(tester), 1.0);

      // Sortie en cours : déjà en fondu, sans disparition brutale.
      await tester.pump(const Duration(milliseconds: 1150));
      expect(opacityOf(tester), lessThan(1.0));
      expect(opacityOf(tester), greaterThan(0.0));

      // Fin de la durée de vie : entièrement sortie.
      await tester.pump(showcaseExitDuration);
      expect(opacityOf(tester), 0.0);
      expect(tester.takeException(), isNull);
    });
  }
}
