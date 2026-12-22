import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_card_view.dart';
import 'package:kahwetne/game/coinche.dart';

/// Issue #734 : les cartes de la couleur d'atout sont dorées.
void main() {
  const heart = CoincheCard(
    suit: Suit.coupes,
    rank: CoincheRank.ace,
    id: 'as-coupe',
  );
  const spade = CoincheCard(
    suit: Suit.epees,
    rank: CoincheRank.ace,
    id: 'as-pique',
  );

  test('coincheIsTrump : seule la couleur du contrat est atout', () {
    const contract = Contract(
      seat: Seat.south,
      value: 80,
      mode: Suit.coupes,
      multiplier: 1,
    );
    expect(coincheIsTrump(heart, contract), isTrue);
    expect(coincheIsTrump(spade, contract), isFalse);
    expect(coincheIsTrump(heart, null), isFalse);
  });

  testWidgets(
    'carte atout : dorure sur toute la carte (#2155)',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CoincheCardView(width: 100, card: heart, trump: true),
          ),
        ),
      );
      final tint = find.byKey(const ValueKey('trump-tint'));
      expect(tint, findsOneWidget);
      expect(tester.getSize(tint).width, 100);
      expect(tester.getSize(tint).height, closeTo(140, 0.01));
      final box = tester.widget<DecoratedBox>(tint);
      final deco = box.decoration as BoxDecoration;
      expect(deco.border!.top.color, coincheTrumpBorder);
    },
  );

  test('couleur d\'atout : jaune (#2155)', () {
    expect(coincheTrumpBorder, const Color(0xFFEAB308));
  });

  testWidgets('carte atout : fond teinté', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CoincheCardView(width: 100, card: heart, trump: true),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('trump-tint')), findsOneWidget);
  });

  testWidgets('carte non atout : pas de teinte', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CoincheCardView(width: 100, card: spade),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('trump-tint')), findsNothing);
  });
}
