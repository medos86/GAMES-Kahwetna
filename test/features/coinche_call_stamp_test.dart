// Tampon BD des annonces de la Belote : libellé et position (#2102).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_call_stamp.dart';
import 'package:kahwetne/features/coinche/coinche_controller.dart';
import 'package:kahwetne/game/coinche.dart';

void main() {
  test('libellés des annonces', () {
    expect(coincheCallLabel(const PassBid()), 'Passe');
    expect(coincheCallLabel(const ContreBid()), 'Contre !');
    expect(coincheCallLabel(const SurcoincheBid()), 'Surcoinche !');
    expect(
      coincheCallLabel(const ValueBid(90, Suit.coupes)),
      startsWith('90 '),
    );
  });

  test('chaque place a son tampon, à un endroit distinct', () {
    final positions = {
      for (final seat in Seat.values) coincheCallStampAlignment(seat),
    };
    expect(positions.length, Seat.values.length);
  });

  testWidgets('le tampon affiche l\'annonce puis s\'efface', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: CoincheCallStamp(action: PassBid())),
        ),
      ),
    );
    final opacity = find.ancestor(
      of: find.byKey(const Key('coincheCallStamp')),
      matching: find.byType(Opacity),
    );
    expect(find.text('Passe'), findsOneWidget);
    expect(tester.widget<Opacity>(opacity).opacity, 1.0);

    await tester.pump(CoincheController.callFxDuration);
    expect(tester.widget<Opacity>(opacity).opacity, 0.0);
  });
}
