import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/widgets/card_flight.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Vol d'une carte entre deux emplacements, réglage coupé ou activé (#224).
Future<BuildContext> _pumpApp(WidgetTester tester) async {
  late BuildContext context;
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (ctx) {
          context = ctx;
          return const Scaffold(body: SizedBox());
        },
      ),
    ),
  );
  return context;
}

// Avance le temps par pas de 50 ms, comme des images réelles : une grosse
// avance d'un coup ne laisse pas le vol démarrer à l'heure de son minuteur.
Future<void> _pumpFor(WidgetTester tester, Duration total) async {
  final steps = total.inMilliseconds ~/ 50;
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cardAnimations.value = false;
  });

  testWidgets('réglage coupé : pas de vol', (tester) async {
    final context = await _pumpApp(tester);
    await flyCard(
      context: context,
      from: const Rect.fromLTWH(0, 0, 40, 60),
      to: () => const Rect.fromLTWH(200, 200, 40, 60),
      child: const SizedBox(key: ValueKey('vol'), width: 40, height: 60),
    );
    expect(find.byKey(const ValueKey('vol')), findsNothing);
  });

  testWidgets('réglage activé : la carte vole puis disparaît', (tester) async {
    cardAnimations.value = true;
    final context = await _pumpApp(tester);
    final done = flyCard(
      context: context,
      from: const Rect.fromLTWH(0, 0, 40, 60),
      to: () => const Rect.fromLTWH(200, 200, 40, 60),
      duration: const Duration(milliseconds: 300),
      child: const SizedBox(key: ValueKey('vol'), width: 40, height: 60),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('vol')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const ValueKey('vol')), findsNothing);
    await done;
  });

  testWidgets('préférence sauvegardée relue au démarrage', (tester) async {
    SharedPreferences.setMockInitialValues({cardAnimationsPrefsKey: true});
    await loadCardAnimations();
    expect(cardAnimations.value, isTrue);
    await setCardAnimations(false);
    expect(cardAnimations.value, isFalse);
  });

  testWidgets('délai : pas de carte avant son tour', (tester) async {
    cardAnimations.value = true;
    final context = await _pumpApp(tester);
    final done = flyCard(
      context: context,
      from: const Rect.fromLTWH(0, 0, 40, 60),
      to: () => const Rect.fromLTWH(200, 200, 40, 60),
      delay: const Duration(milliseconds: 200),
      duration: const Duration(milliseconds: 300),
      child: const SizedBox(key: ValueKey('retard'), width: 40, height: 60),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('retard')), findsNothing);
    await _pumpFor(tester, const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('retard')), findsNothing);
    await done;
  });

  testWidgets('départ absent : aucun vol, pas d\'erreur', (tester) async {
    cardAnimations.value = true;
    final context = await _pumpApp(tester);
    await flyCard(
      context: context,
      from: null,
      to: () => const Rect.fromLTWH(200, 200, 40, 60),
      child: const SizedBox(key: ValueKey('absent'), width: 40, height: 60),
    );
    expect(find.byKey(const ValueKey('absent')), findsNothing);
  });

  testWidgets('rectOfKey : position d\'un widget affiché, null sinon', (
    tester,
  ) async {
    final key = GlobalKey();
    final orphan = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            Positioned(
              left: 30,
              top: 40,
              child: SizedBox(key: key, width: 50, height: 70),
            ),
          ],
        ),
      ),
    );
    expect(rectOfKey(key), const Rect.fromLTWH(30, 40, 50, 70));
    expect(rectOfKey(orphan), isNull);
  });

  testWidgets('la carte suit une cible qui bouge pendant le vol (#238)', (
    tester,
  ) async {
    cardAnimations.value = true;
    final context = await _pumpApp(tester);
    var target = const Rect.fromLTWH(200, 200, 40, 60);
    final done = flyCard(
      context: context,
      from: const Rect.fromLTWH(0, 0, 40, 60),
      to: () => target,
      duration: const Duration(milliseconds: 300),
      child: const SizedBox(key: ValueKey('suit'), width: 40, height: 60),
    );
    await tester.pump(const Duration(milliseconds: 100));
    final before = tester.getTopLeft(find.byKey(const ValueKey('suit')));
    // La mise en page bouge : la cible part à droite.
    target = const Rect.fromLTWH(600, 200, 40, 60);
    await tester.pump(const Duration(milliseconds: 100));
    final after = tester.getTopLeft(find.byKey(const ValueKey('suit')));
    expect(after.dx, greaterThan(before.dx + 10));
    await tester.pump(const Duration(seconds: 1));
    await done;
  });

  testWidgets('vol en transformation : position et taille', (tester) async {
    cardAnimations.value = true;
    final context = await _pumpApp(tester);
    final done = flyCard(
      context: context,
      from: const Rect.fromLTWH(0, 0, 40, 60),
      to: () => const Rect.fromLTWH(200, 0, 80, 60),
      duration: const Duration(milliseconds: 300),
      curve: Curves.linear,
      child: const SizedBox(key: ValueKey('mi'), width: 40, height: 60),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final rect = tester.getRect(find.byKey(const ValueKey('mi')));
    expect(rect.left, closeTo(100, 2));
    expect(rect.width, closeTo(60, 2));
    await tester.pump(const Duration(seconds: 1));
    await done;
  });

  testWidgets('maintien : la carte reste à sa place pendant le délai', (
    tester,
  ) async {
    cardAnimations.value = true;
    final context = await _pumpApp(tester);
    final done = flyCard(
      context: context,
      from: const Rect.fromLTWH(10, 10, 40, 60),
      to: () => const Rect.fromLTWH(200, 200, 40, 60),
      delay: const Duration(milliseconds: 200),
      hold: true,
      child: const SizedBox(key: ValueKey('tient'), width: 40, height: 60),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.getTopLeft(find.byKey(const ValueKey('tient'))),
      const Offset(10, 10),
    );
    await _pumpFor(tester, const Duration(seconds: 1));
    await done;
    expect(find.byKey(const ValueKey('tient')), findsNothing);
  });
}
