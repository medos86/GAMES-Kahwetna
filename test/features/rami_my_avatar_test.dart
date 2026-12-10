// Avatar du joueur sous ses cartes, au milieu (issue #1166).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';

void main() {
  testWidgets('le badge du joueur affiche son nom', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: RamiSeatBadge(name: 'Toi', cards: 13)),
        ),
      ),
    );
    expect(find.text('Toi'), findsOneWidget);
  });
}
