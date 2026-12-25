import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';
import 'package:kahwetne/features/rami/rami_hand_spread.dart';
import 'package:kahwetne/features/rami/rami_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Pioche de Rami avec animation : la carte vole pendant l'action puis
// disparaît à l'arrivée sur la vraie carte de la main (#224, #238).
/// Copies visibles d'une carte : celles sous un [Opacity] à 0 (case en attente d'arrivée) sont exclues.
int visibleCopies(String id) {
  final copies = find
      .byWidgetPredicate((w) => w is RamiCardView && w.card.id == id)
      .evaluate();
  var count = 0;
  for (final element in copies) {
    var hidden = false;
    element.visitAncestorElements((ancestor) {
      final w = ancestor.widget;
      if (w is Opacity && w.opacity == 0) hidden = true;
      return !hidden;
    });
    if (!hidden) count++;
  }
  return count;
}

// L'écran précharge un interstitiel : sans plugin en test, sa libération lève une exception.
const _adChannel = MethodChannel('plugins.flutter.io/google_mobile_ads');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cardAnimations.value = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_adChannel, (call) async => null);
  });

  tearDown(() {
    cardAnimations.value = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_adChannel, null);
  });

  testWidgets('la pioche lance un vol qui se termine sur la main', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
      ),
    );
    // Laisse le chargement asynchrone (restore) finir : la donne démarre alors.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    // Attend la fin de la donne (environ 2 s, #876) avant de mesurer.
    await tester.pump(const Duration(seconds: 3));

    final backs = find.byType(RamiBackView);
    final before = backs.evaluate().length;
    await tester.tap(backs.first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    // Pendant le vol : au moins une copie de dos en plus à l'écran (#876 : la donne
    // est plus lente, on compare donc à l'avant-pioche et non au total final).
    final during = backs.evaluate().length;
    expect(during, greaterThan(before));
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('la défausse lance un vol vers la défausse', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
      ),
    );
    // Laisse le chargement asynchrone (restore) finir : la donne démarre alors.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump(const Duration(seconds: 3));

    // Piocher d'abord : la défausse n'est possible qu'ensuite.
    await tester.tap(find.byType(RamiBackView).first);
    await tester.pump(const Duration(seconds: 3));

    // Première carte de la main (rangée du fond, à gauche, #2209).
    final cards = tester.widgetList<RamiCardView>(find.descendant(
      of: find.byType(RamiHandSpread),
      matching: find.byType(RamiCardView),
    ));
    double rank(RamiCardView c) {
      final p = tester.getTopLeft(find.byWidget(c));
      return p.dx + p.dy;
    }

    final first = cards.reduce((a, b) => rank(a) <= rank(b) ? a : b);
    final id = first.card.id;
    // Coin haut-gauche : la seule partie jamais recouverte.
    await tester.tapAt(
      tester.getTopLeft(find.byWidget(first)) + const Offset(14, 24),
    );
    await tester.pump();
    expect(
      find.byWidgetPredicate((w) => w is RamiCardView && w.selected),
      findsOneWidget,
    );
    // #906 : plus de bouton rouge ; la défausse elle-même reçoit la carte sélectionnée.
    expect(find.byTooltip(Strings.actDiscard), findsNothing);
    final pileTap = tester.widget<GestureDetector>(
      find.byKey(const ValueKey('discard_tap')),
    );
    expect(pileTap.onTap, isNotNull);
    pileTap.onTap!();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
    // Défaussée : plus aucune carte sélectionnée, et elle est sur la défausse.
    expect(
      find.byWidgetPredicate((w) => w is RamiCardView && w.selected),
      findsNothing,
    );
    // Une seule copie visible : les cases masquées (opacité 0) ne comptent pas (#878).
    final diag = [
      for (final e in find
          .byWidgetPredicate((w) => w is RamiCardView && w.card.id == id)
          .evaluate())
        '${tester.getTopLeft(find.byWidget(e.widget))} '
            '${e.debugGetDiagnosticChain().skip(1).take(14).map((a) => '${a.widget.runtimeType}${a.widget.key ?? ''}').join('<')}'
    ].join(' || ');
    // ignore: avoid_print
    print('DIAG id=$id top=${tester.getTopLeft(find.byKey(const ValueKey('discard_tap')))} $diag');
    expect(visibleCopies(id), 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('la donne initiale vole depuis la pioche (#238)', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: RamiScreen(difficulty: Difficulty.facile, targetScore: 100),
      ),
    );
    // Laisse le chargement asynchrone (restore) finir : la donne démarre alors.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    await tester.pump();
    // Milieu de la donne (#876 : environ 2 s) : des cartes sont encore en vol.
    // Par pas de 50 ms, comme des images réelles : chaque vol démarre à l'heure de son délai.
    for (var i = 0; i < 18; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    // Les cartes volent en dos (adversaires) ou de face (moi) : on compte les deux.
    final flying = find.byWidgetPredicate(
      (w) => w is RamiCardView || w is RamiBackView,
    );
    final during = flying.evaluate().length;
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.takeException(), isNull);
    final settled = flying.evaluate().length;
    // Pendant la donne, des copies volent en plus des cartes déjà posées.
    expect(during, greaterThan(settled));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
