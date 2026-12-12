// Chip « valeur / minimum » des paquets posés, sous mon avatar (#1620).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';

void main() {
  testWidgets('badge : le chip de valeur est affiché sous l\'avatar',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: RamiSeatBadge(
          name: 'Moi',
          cards: 5,
          pointsChip: Text('37 / 51'),
        ),
      ),
    );
    expect(find.text('37 / 51'), findsOneWidget);
  });

  testWidgets('badge : le chip ne bloque pas le tap sur l\'avatar',
      (tester) async {
    var seatTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: RamiSeatBadge(
          name: 'Moi',
          cards: 5,
          onTap: () => seatTaps++,
          pointsChip: const Text('37 / 51'),
        ),
      ),
    );
    await tester.tap(find.text('Moi'));
    expect(seatTaps, 1);
  });

  testWidgets('badge : sans chip hors pose avant ouverture', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RamiSeatBadge(name: 'Moi', cards: 5)),
    );
    expect(find.textContaining(' / '), findsNothing);
  });
}
