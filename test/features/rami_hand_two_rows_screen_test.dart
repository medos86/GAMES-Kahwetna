import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';
import 'package:kahwetne/features/rami/rami_hand_rows_toggle.dart';
import 'package:kahwetne/features/rami/rami_hand_spread.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #2209 : la main de 14 cartes s'affiche sur deux rangées, sans débordement.
void main() {
  // Sans plugin en test, la libération de la pub lève une exception.
  const ads = MethodChannel('plugins.flutter.io/google_mobile_ads');
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(ads, (call) async => null);
  });

  for (final size in const [Size(360, 640), Size(390, 844)]) {
    testWidgets('Rami : main sur deux rangées en $size', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(seconds: 1));

      final hand = find.descendant(
        of: find.byType(RamiHandSpread),
        matching: find.byType(RamiCardView),
      );
      final tops = [
        for (var i = 0; i < hand.evaluate().length; i++)
          tester.getTopLeft(hand.at(i)).dy,
      ]..sort();
      expect(tops.length, greaterThanOrEqualTo(14));
      expect(tops.last - tops.first, greaterThan(40));
      expect(tester.takeException(), isNull);

      // Toggle : la main repasse sur une rangée, choix mémorisé.
      final spread = find.byType(RamiHandSpread);
      final twoRowsHeight = tester.getSize(spread).height;
      await tester.tap(find.byKey(const Key('ramiRowsToggle')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getSize(spread).height, isNot(twoRowsHeight));
      expect(find.byIcon(Icons.density_large), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(ramiTwoRowsKey), isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    });
  }
}
