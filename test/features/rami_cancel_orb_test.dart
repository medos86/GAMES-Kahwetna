// Annuler pendant la pose (#1656) : l'avatar devient un bouton rouge 3D pulsant.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_cancel_orb.dart';
import 'package:kahwetne/features/rami/rami_seat_badge.dart';

void main() {
  testWidgets('le bouton annuler affiche un ✕ gras au centre', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RamiCancelOrb(label: 'Annuler', onTap: () {}),
      ),
    );
    expect(find.text('✕'), findsOneWidget);
    final text = tester.widget<Text>(find.text('✕'));
    expect(text.style?.fontWeight, FontWeight.w900);
  });

  testWidgets('toucher le bouton annuler appelle onTap', (tester) async {
    var cancels = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RamiCancelOrb(label: 'Annuler', onTap: () => cancels++),
        ),
      ),
    );
    await tester.tap(find.byType(RamiCancelOrb));
    expect(cancels, 1);
  });

  testWidgets('le bouton remplace l\'avatar du siège', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RamiSeatBadge(
          name: 'Moi',
          cards: 5,
          replacement: RamiCancelOrb(label: 'Annuler', onTap: () {}),
        ),
      ),
    );
    expect(find.byType(RamiCancelOrb), findsOneWidget);
    expect(find.text('Moi'), findsNothing);
  });

  testWidgets('le bouton annuler ne déclenche pas le popup du siège',
      (tester) async {
    var cancels = 0;
    var seatTaps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: RamiSeatBadge(
          name: 'Moi',
          cards: 5,
          onTap: () => seatTaps++,
          replacement: RamiCancelOrb(
            label: 'Annuler',
            onTap: () => cancels++,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(RamiCancelOrb));
    expect(cancels, 1);
    expect(seatTaps, 0);
  });

  testWidgets('sans remplacement, l\'avatar reste le nom du siège',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RamiSeatBadge(name: 'Moi', cards: 5)),
    );
    expect(find.text('Moi'), findsOneWidget);
    expect(find.byType(RamiCancelOrb), findsNothing);
  });

  testWidgets('avec une icône, l\'orbe affiche la flèche au lieu du ✕',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RamiCancelOrb(
          label: 'Remettre',
          icon: Icons.undo,
          onTap: () {},
        ),
      ),
    );
    expect(find.text('✕'), findsNothing);
    expect(find.byKey(const Key('ramiOrbIcon')), findsOneWidget);
    expect(find.byIcon(Icons.undo), findsOneWidget);
  });
}
