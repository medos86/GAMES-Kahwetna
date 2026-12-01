import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_contract_suit_shield.dart';
import 'package:kahwetne/game/coinche.dart';

void main() {
  Widget host(CoincheSuit mode, int value) => Directionality(
        textDirection: TextDirection.ltr,
        child: CoincheContractSuitShield(
          value: value,
          mode: mode,
          label: 'Taux de l\'annonce : $value',
        ),
      );

  testWidgets(
    'affiche la valeur au-dessus du symbole de la couleur',
    (tester) async {
      await tester.pumpWidget(host(CoincheSuit.coupes, 80));
      expect(find.text('80'), findsOneWidget);
      expect(find.text('♥'), findsWidgets);
      final valueY = tester.getCenter(find.text('80')).dy;
      final symbolY = tester.getCenter(find.text('♥').first).dy;
      expect(valueY, lessThan(symbolY));
    },
  );

  testWidgets('chaque couleur a son symbole', (tester) async {
    const expected = {
      CoincheSuit.deniers: '♦',
      CoincheSuit.coupes: '♥',
      CoincheSuit.epees: '♠',
      CoincheSuit.batons: '♣',
    };
    for (final entry in expected.entries) {
      await tester.pumpWidget(host(entry.key, 90));
      expect(find.text(entry.value), findsWidgets, reason: entry.key.name);
    }
  });

  testWidgets('libellé d\'accessibilité porte le taux', (tester) async {
    await tester.pumpWidget(host(CoincheSuit.epees, 100));
    expect(
      find.bySemanticsLabel('Taux de l\'annonce : 100'),
      findsOneWidget,
    );
  });
}
