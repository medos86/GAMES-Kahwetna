// Domino (#1132) : défausse plus grande, pulsation discrète quand le joueur doit piocher.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';
import 'package:kahwetne/widgets/pulse_glow.dart';

void main() {
  const unit = 40.0;

  testWidgets('défausse : pulsation active quand le joueur doit piocher', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DominoPile(unit: unit, count: 5, bounce: true),
        ),
      ),
    );
    await tester.pump();

    final glow = tester.widget<PulseGlow>(find.byType(PulseGlow));
    expect(glow.active, isTrue);
    // Pulsation discrète : halo réduit.
    expect(glow.radius, lessThanOrEqualTo(8));
  });

  testWidgets('défausse : pas de pulsation tant que le joueur peut jouer', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DominoPile(unit: unit, count: 5, bounce: false),
        ),
      ),
    );
    await tester.pump();

    expect(tester.widget<PulseGlow>(find.byType(PulseGlow)).active, isFalse);
  });

  testWidgets('défausse : plus grande qu’avant (2.8 × unité)', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: DominoPile(unit: unit, count: 5, bounce: false),
        ),
      ),
    );
    await tester.pump();

    final size = tester.getSize(find.byType(DominoPile));
    expect(size.width, closeTo(unit * 2.8, 0.5));
    expect(size.height, greaterThanOrEqualTo(unit * 2.8));
    expect(tester.takeException(), isNull);
  });
}
