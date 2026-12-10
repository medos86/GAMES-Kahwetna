import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';
import 'package:kahwetne/features/rami/rami_hand_layout.dart';
import 'package:kahwetne/game/common.dart';
import 'package:kahwetne/game/rami.dart' as rules;
import 'package:material_ui/material_ui.dart';

void main() {
  test('la carte sélectionnée remonte dans la main (#1584)', () {
    expect(ramiSelectLift, greaterThan(0));
    expect(ramiSelectLift, lessThan(0.5));
  });

  testWidgets('la carte sélectionnée a un halo lumineux', (tester) async {
    const card = rules.RamiCard(id: 'c1', suit: Suit.coupes, rank: 7);
    final app = MaterialApp(
      home: Scaffold(
        body: RamiCardView(card: card, width: 80, selected: true),
      ),
    );
    await tester.pumpWidget(app);
    final finder = find.descendant(
      of: find.byType(RamiCardView),
      matching: find.byType(Container),
    );
    final container = tester.widget<Container>(finder.first);
    final decoration = container.decoration as BoxDecoration;
    // Pas d'ombre lumineuse débordante : elle masquerait les cartes voisines.
    expect(decoration.boxShadow!.length, 1);
    expect(decoration.border, isNotNull);
    expect(find.byType(ColoredBox), findsOneWidget);
  });

  testWidgets('la carte non sélectionnée n\'a pas de halo', (tester) async {
    const card = rules.RamiCard(id: 'c2', suit: Suit.epees, rank: 3);
    final app = MaterialApp(
      home: Scaffold(
        body: RamiCardView(card: card, width: 80),
      ),
    );
    await tester.pumpWidget(app);
    final finder = find.descendant(
      of: find.byType(RamiCardView),
      matching: find.byType(Container),
    );
    final container = tester.widget<Container>(finder.first);
    final decoration = container.decoration as BoxDecoration;
    expect(decoration.boxShadow!.length, 1);
    expect(decoration.border, isNull);
    expect(find.byType(ColoredBox), findsNothing);
  });
}
