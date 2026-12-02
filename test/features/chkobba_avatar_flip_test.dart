// Rotation 3D de l'avatar après une prise (#988) : une fois par prise, puis retour initial.
import 'dart:math' show pi;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/card_animations.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/features/chkobba/chkobba_screen.dart';

const _flipKey = ValueKey('chkobba-avatar-flip');

Widget _app(int trigger) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: ChkobbaAvatarFlip(
          trigger: trigger,
          child: const SizedBox(width: 40, height: 40),
        ),
      ),
    ),
  );
}

Widget _appWithStats(int trigger, int won, int chkobbas) {
  return MaterialApp(
    home: Scaffold(
      body: Center(
        child: ChkobbaAvatarFlip(
          trigger: trigger,
          wonCards: won,
          chkobbas: chkobbas,
          child: const SizedBox(width: 40, height: 40),
        ),
      ),
    ),
  );
}

void main() {
  setUp(() => cardAnimations.value = true);

  testWidgets('verso : cartes et Chkobbas pendant la prise (#1287)',
      (tester) async {
    await tester.pumpWidget(_appWithStats(0, 3, 1));
    await tester.pumpWidget(_appWithStats(1, 3, 1));
    // Au milieu du tour, l'avatar montre son verso.
    await tester.pump(ChkobbaAvatarFlip.duration * 0.5);

    final won = tester.widget<Text>(
      find.byKey(const ValueKey('chkobba-back:won')),
    );
    expect(won.data, '3');
    expect(won.data, isNot(contains(Strings.seatWonCards)));
    expect(find.byKey(const ValueKey('chkobba-star-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('chkobba-star-1')), findsNothing);
  });

  testWidgets('une étoile par Chkobba, aucune sans Chkobba (#1300)',
      (tester) async {
    await tester.pumpWidget(_appWithStats(0, 5, 2));
    await tester.pumpWidget(_appWithStats(1, 5, 2));
    await tester.pump(ChkobbaAvatarFlip.duration * 0.5);
    expect(find.byKey(const ValueKey('chkobba-star-0')), findsOneWidget);
    expect(find.byKey(const ValueKey('chkobba-star-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('chkobba-star-2')), findsNothing);
  });

  testWidgets('pas d’étoile sans Chkobba (#1300)', (tester) async {
    await tester.pumpWidget(_appWithStats(0, 2, 0));
    await tester.pumpWidget(_appWithStats(1, 2, 0));
    await tester.pump(ChkobbaAvatarFlip.duration * 0.5);
    expect(find.byKey(const ValueKey('chkobba-star-0')), findsNothing);
  });

  testWidgets('pas de rotation sans nouvelle prise', (tester) async {
    await tester.pumpWidget(_app(0));
    await tester.pumpWidget(_app(0));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byKey(_flipKey), findsNothing);
  });

  testWidgets('rotation à chaque prise puis retour initial', (tester) async {
    await tester.pumpWidget(_app(0));
    await tester.pumpWidget(_app(1));
    await tester.pump(const Duration(milliseconds: 300));

    // En plein tour : une transformation 3D est appliquée.
    final mid = tester.widget<Transform>(find.byKey(_flipKey));
    expect(mid.transform.storage[0], isNot(closeTo(1, 1e-3)));

    // Fin : plus de transformation, l'avatar est à sa place.
    await tester.pumpAndSettle();
    expect(find.byKey(_flipKey), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('trou visible sous l’avatar pendant la prise (#1137)', (
    tester,
  ) async {
    await tester.pumpWidget(_app(0));
    await tester.pumpWidget(_app(1));
    // Tenue à π : demi-tour (cos π = -1), trou affiché, avatar masqué mais à sa place.
    await tester.pump(const Duration(milliseconds: 900));
    final half = tester.widget<Transform>(find.byKey(_flipKey));
    expect(half.transform.storage[0], closeTo(-1, 1e-2));
    expect(find.byKey(const ValueKey('chkobba-avatar-hole')), findsOneWidget);
    final hidden = tester.widget<Visibility>(
      find.descendant(
        of: find.byKey(_flipKey),
        matching: find.byType(Visibility),
      ),
    );
    expect(hidden.visible, isFalse);
    expect(tester.takeException(), isNull);

    // Fin : second demi-tour refermé, avatar réaffiché sans transformation.
    await tester.pumpAndSettle();
    expect(find.byKey(_flipKey), findsNothing);
    expect(find.byKey(const ValueKey('chkobba-avatar-hole')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('séquence : ouverture π, tenue π, fermeture 2π', () {
    expect(ChkobbaAvatarFlip.angleAt(0), 0);
    expect(
      ChkobbaAvatarFlip.angleAt(ChkobbaAvatarFlip.openEnd),
      closeTo(pi, 1e-9),
    );
    expect(ChkobbaAvatarFlip.angleAt(0.5), closeTo(pi, 1e-9));
    expect(ChkobbaAvatarFlip.angleAt(1), closeTo(2 * pi, 1e-9));
  });

  testWidgets('pas de rotation si animations désactivées', (tester) async {
    cardAnimations.value = false;
    await tester.pumpWidget(_app(0));
    await tester.pumpWidget(_app(1));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(_flipKey), findsNothing);
  });
}
