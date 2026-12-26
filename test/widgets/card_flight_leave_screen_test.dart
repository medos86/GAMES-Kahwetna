import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/audio/sounds.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/coinche/coinche_screen.dart';
import 'package:kahwetne/widgets/card_flight.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Quitter un jeu pendant la donne : plus aucune carte ni son ensuite (#2225).
const _card = ValueKey('vol');

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    cardAnimations.value = true;
  });

  tearDown(() => cardAnimations.value = false);

  Future<BuildContext> openGame(WidgetTester tester) async {
    late BuildContext game;
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('menu'))),
    );
    unawaited(
      tester.state<NavigatorState>(find.byType(Navigator)).push(
            MaterialPageRoute<void>(
              builder: (_) => Builder(
                builder: (ctx) {
                  game = ctx;
                  return const Scaffold(body: SizedBox());
                },
              ),
            ),
          ),
    );
    await tester.pumpAndSettle();
    return game;
  }

  Future<void> deal(BuildContext context, {Duration delay = Duration.zero}) =>
      flyCard(
        context: context,
        from: const Rect.fromLTWH(0, 0, 40, 60),
        to: () => const Rect.fromLTWH(200, 200, 40, 60),
        duration: const Duration(seconds: 2),
        delay: delay,
        hold: true,
        child: const SizedBox(key: _card, width: 40, height: 60),
      );

  testWidgets('retour au menu : vols en cours et en attente retirés',
      (tester) async {
    final game = await openGame(tester);
    var ended = 0;
    unawaited(deal(game).whenComplete(() => ended++));
    unawaited(
      deal(game, delay: const Duration(seconds: 3))
          .whenComplete(() => ended++),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(_card), findsNWidgets(2));

    Navigator.of(game).pop();
    await tester.pump();
    await tester.pump();
    expect(find.byKey(_card), findsNothing);
    expect(ended, 2);

    // Pendant la transition de sortie, aucune nouvelle carte ne part.
    unawaited(deal(game));
    await tester.pump();
    expect(find.byKey(_card), findsNothing);
    await tester.pumpAndSettle();
  });

  testWidgets('quitter la coinche coupe les sons de donne', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: CoincheScreen(difficulty: Difficulty.facile, targetScore: 1000),
      ),
    );
    await tester.pump();
    Sounds.playDealAt(const [Duration(seconds: 5)]);
    expect(Sounds.pendingDealSounds, 1);
    await tester.pumpWidget(const SizedBox());
    expect(Sounds.pendingDealSounds, 0);
  });
}
