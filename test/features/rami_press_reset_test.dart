import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Un appui resté ouvert (tap sur un paquet posé) ne doit pas faire glisser une autre carte :
// le nouvel appui remplace l'ancien, sans fantôme de la première carte (#fantôme dans la main).
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cardAnimations.value = false;
  });

  testWidgets('un nouvel appui remplace un appui resté ouvert', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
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

    // Les deux cartes les plus basses sont dans la main.
    final views = find.byType(RamiCardView).evaluate().map((e) => e.widget as RamiCardView).toList();
    expect(views.length, greaterThanOrEqualTo(2));
    views.sort((a, b) => b.card.id.compareTo(a.card.id));
    final a = views.first.card.id;
    final b = views[1].card.id;
    expect(a, isNot(b));

    final centerA = tester.getCenter(find.byWidgetPredicate((w) => w is RamiCardView && w.card.id == a).first);
    final centerB = tester.getCenter(find.byWidgetPredicate((w) => w is RamiCardView && w.card.id == b).first);

    // Appui sur A jamais relâché, puis appui sur B et glisser.
    await tester.startGesture(centerA);
    await tester.pump();
    final gestureB = await tester.startGesture(centerB);
    await tester.pump();
    await gestureB.moveBy(const Offset(0, -120));
    await tester.pump();

    expect(tester.takeException(), isNull);
    // Pendant le glisser, A n'a pas de copie fantôme (seule la main la montre).
    expect(
      find.byWidgetPredicate((w) => w is RamiCardView && w.card.id == a).evaluate().length,
      1,
    );

    await gestureB.up();
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
