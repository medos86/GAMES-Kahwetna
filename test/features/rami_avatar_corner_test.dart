// Pastille annuler sur mon avatar (#1619) : visible pendant la pose, sans casser le tap sur l'avatar.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_action_button.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';

void main() {
  testWidgets('badge : la pastille d\'action est affichée au-dessus de l\'avatar',
      (tester) async {
    var cancels = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: RamiSeatBadge(
          name: 'Moi',
          cards: 5,
          cornerAction: RamiActionButton(
            label: 'Annuler',
            icon: Icons.close,
            onTap: () => cancels++,
            iconOnly: true,
          ),
        ),
      ),
    );
    expect(find.byType(RamiActionButton), findsOneWidget);
    await tester.tap(find.byType(RamiActionButton));
    expect(cancels, 1);
  });

  testWidgets('badge : toucher l\'avatar ouvre toujours le popup du siège',
      (tester) async {
    var seatTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: RamiSeatBadge(
          name: 'Moi',
          cards: 5,
          onTap: () => seatTaps++,
          cornerAction: RamiActionButton(
            label: 'Annuler',
            icon: Icons.close,
            onTap: () {},
            iconOnly: true,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Moi'));
    expect(seatTaps, 1);
  });

  testWidgets('badge : sans pastille, rien d\'ajouté hors pose',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RamiSeatBadge(name: 'Moi', cards: 5)),
    );
    expect(find.byType(RamiActionButton), findsNothing);
  });
}
