import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/rami/rami_card_corner.dart';
import 'package:kahwetne/features/rami/rami_card_view.dart';
import 'package:kahwetne/game/rami.dart' as rules;

/// Issue #1385 : en zoom arrière, un paquet n'affiche que le quart haut-gauche des cartes.
void main() {
  const card = rules.RamiCard(
    id: 'deniers-1-0',
    suit: rules.RamiSuit.deniers,
    rank: 1,
  );

  test('le quart haut-gauche est affiché sous 36 px de large seulement', () {
    expect(ramiMeldShowsCorner(20), isTrue);
    expect(ramiMeldShowsCorner(35.9), isTrue);
    expect(ramiMeldShowsCorner(36), isFalse);
    expect(ramiMeldShowsCorner(60), isFalse);
  });

  testWidgets('la carte garde la taille du slot et est découpée', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: RamiCardCorner(card: card, cardWidth: 24)),
      ),
    );
    final slot = tester.getSize(find.byType(RamiCardCorner));
    expect(slot.width, 24);
    expect(slot.height, closeTo(24 * 1.4, 0.01));
    expect(find.byType(ClipRect), findsOneWidget);
    final view = tester.widget<RamiCardView>(find.byType(RamiCardView));
    expect(view.width, 48);
  });
}
