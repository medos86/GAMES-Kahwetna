import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_bidder_badge.dart';
import 'package:kahwetne/game/coinche.dart';

/// Issue #2098 : le contrat (valeur + couleur) s'affiche à côté de l'annonceur,
/// et nulle part ailleurs.
void main() {
  const contract = Contract(
    seat: Seat.north,
    value: 80,
    mode: Suit.coupes,
    multiplier: 1,
  );

  Widget host(Seat seat, Contract? c) => MaterialApp(
        home: Scaffold(
          body: CoincheBidderTag(seat: seat, contract: c),
        ),
      );

  testWidgets('affiche « 80 ♥ » à côté de l’annonceur', (tester) async {
    await tester.pumpWidget(host(Seat.north, contract));
    expect(find.byKey(const Key('coincheBidderTag')), findsOneWidget);
    expect(find.text('80 ♥'), findsOneWidget);
  });

  testWidgets('rien pour un autre siège', (tester) async {
    await tester.pumpWidget(host(Seat.east, contract));
    expect(find.byKey(const Key('coincheBidderTag')), findsNothing);
  });

  testWidgets('rien tant qu’il n’y a pas d’annonce', (tester) async {
    await tester.pumpWidget(host(Seat.north, null));
    expect(find.byKey(const Key('coincheBidderTag')), findsNothing);
  });
}
