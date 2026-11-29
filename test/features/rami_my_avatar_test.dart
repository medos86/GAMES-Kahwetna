// Avatar du joueur sous ses cartes, au milieu (issue #1166) : le badge garde son nom et son action.
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';

void main() {
  testWidgets('le badge du joueur affiche son nom, centré sous la main', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: RamiSeatBadge(name: 'Toi', cards: 13)),
        ),
      ),
    );
    expect(find.text('Toi'), findsOneWidget);
    final center = tester.getCenter(find.byType(RamiSeatBadge));
    expect((center.dx - tester.view.physicalSize.width / tester.view.devicePixelRatio / 2).abs(), lessThan(1));
  });
}
