// Remettre la carte prise (#1619) : le bouton remplace l'avatar à sa place,
// il n'est plus posé en coin par-dessus.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_cancel_orb.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';

void main() {
  testWidgets('remettre : le bouton remplace l\'avatar sans pastille en coin',
      (tester) async {
    var returns = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: RamiSeatBadge(
          name: 'Moi',
          cards: 5,
          replacement: RamiCancelOrb(
            label: 'Remettre',
            icon: Icons.undo,
            onTap: () => returns++,
            size: 40,
          ),
        ),
      ),
    );
    expect(find.byType(RamiCancelOrb), findsOneWidget);
    expect(find.byKey(const Key('ramiOrbIcon')), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(RamiCancelOrb),
        matching: find.byType(Positioned),
      ),
      findsNothing,
    );
    await tester.tap(find.byType(RamiCancelOrb));
    expect(returns, 1);
  });
}
