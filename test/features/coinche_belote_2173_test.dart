import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_card_view.dart';
import 'package:kahwetne/features/coinche/coinche_throw_motion.dart';
import 'package:kahwetne/game/coinche.dart';

/// Issue #2173 : atout doré plus attirant et jet de carte avec arc et rotation.
void main() {
  const trumpCard = CoincheCard(
    suit: Suit.coupes,
    rank: CoincheRank.ace,
    id: 'as-coupe',
  );

  group('trajectoire du jet', () {
    test('départ et arrivée sans décalage', () {
      for (final trump in [true, false]) {
        final start = coincheThrowPose(0, trump: trump);
        final end = coincheThrowPose(1, trump: trump);
        expect(start.lift, 0);
        expect(start.angle, 0);
        expect(start.scale, 1);
        expect(start.glow, 0);
        expect(end.lift, closeTo(0, 1e-9));
        expect(end.angle, closeTo(0, 1e-9));
        expect(end.scale, closeTo(1, 1e-9));
        expect(end.glow, closeTo(0, 1e-9));
      }
    });

    test('au milieu : arc, rotation et zoom visibles', () {
      final mid = coincheThrowPose(0.5, trump: false);
      expect(mid.lift, greaterThan(0));
      expect(mid.angle, greaterThan(0));
      expect(mid.scale, greaterThan(1));
    });

    test('la lueur dorée n\'existe que pour un atout', () {
      expect(coincheThrowPose(0.5, trump: true).glow, closeTo(1, 1e-9));
      expect(coincheThrowPose(0.5, trump: false).glow, 0);
    });

    test('t hors de 0..1 est ramené dans l\'intervalle', () {
      expect(coincheThrowPose(-1, trump: false).lift, 0);
      expect(coincheThrowPose(2, trump: false).lift, closeTo(0, 1e-9));
    });
  });

  testWidgets('cadre du jet à la taille du rect (#2173)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              Positioned.fromRect(
                rect: const Rect.fromLTWH(10, 10, 100, 140),
                child: coincheThrowFrame(
                  rect: const Rect.fromLTWH(10, 10, 100, 140),
                  t: 0.5,
                  card: trumpCard,
                  width: 100,
                  trump: true,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.byType(CoincheCardView), findsOneWidget);
    final size = tester.getSize(find.byType(CoincheCardView));
    expect(size.width, 100);
    expect(find.byType(Transform), findsWidgets);
  });

  testWidgets('atout en vol : lueur dorée (#2173)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: coincheThrowFrame(
            rect: const Rect.fromLTWH(0, 0, 100, 140),
            t: 0.5,
            card: trumpCard,
            width: 100,
            trump: true,
          ),
        ),
      ),
    );
    final glowing = find.byWidgetPredicate(
      (w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).boxShadow != null &&
          (w.decoration as BoxDecoration).boxShadow!.isNotEmpty &&
          (w.decoration as BoxDecoration).boxShadow!.first.color.a > 0,
    );
    expect(glowing, findsWidgets);
  });

  testWidgets('atout : reflet doré en dégradé (#2173)', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CoincheCardView(width: 100, card: trumpCard, trump: true),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('trump-sheen')), findsOneWidget);
    final sheen = tester.widget<DecoratedBox>(
      find.byKey(const ValueKey('trump-sheen')),
    );
    final deco = sheen.decoration as BoxDecoration;
    expect(deco.gradient, isA<LinearGradient>());
    expect(find.byKey(const ValueKey('trump-tint')), findsOneWidget);
  });
}
