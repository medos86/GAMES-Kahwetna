// Une étoile par Chkobba sur le bord bas du verso de l'avatar (#1300).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';

Widget _app(int trigger, int chkobbas) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: ChkobbaAvatarFlip(
          trigger: trigger,
          wonCards: 4,
          chkobbas: chkobbas,
          child: const SizedBox(width: 40, height: 40),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() => cardAnimations.value = true);

  // Pendant la tenue (face arrière visible), chaque Chkobba ajoute une étoile.
  for (final count in [0, 1, 3]) {
    testWidgets(
      '$count Chkobba(s) → $count étoile(s) au verso',
      (tester) async {
        await tester.pumpWidget(_app(0, count));
        await tester.pumpWidget(_app(1, count));
        await tester.pump(ChkobbaAvatarFlip.duration * 0.5);

        expect(find.text('★'), findsNWidgets(count));
      },
    );
  }
}
