import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/widgets/player_ring.dart';

void main() {
  testWidgets('affiche l\'enfant dans un anneau circulaire à dégradé', (
    tester,
  ) async {
    const key = Key('avatar');
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: PlayerRing(color: Colors.blue, child: SizedBox(key: key)),
        ),
      ),
    );

    expect(find.byKey(key), findsOneWidget);
    final container = tester.widget<Container>(
      find.descendant(
        of: find.byType(PlayerRing),
        matching: find.byType(Container),
      ),
    );
    final decoration = container.decoration as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    final gradient = decoration.gradient as RadialGradient;
    expect(gradient.colors, hasLength(3));
    expect(gradient.colors[1], Colors.blue);
  });
}
