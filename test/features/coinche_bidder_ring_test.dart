import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/coinche/coinche_bidder_badge.dart';
import 'package:kahwetne/features/coinche/coinche_card_view.dart';
import 'package:kahwetne/features/coinche/coinche_contract_label.dart';
import 'package:kahwetne/game/coinche.dart';

/// Issue #1186 : anneau 3D de l'annonceur (vert coéquipier, rouge adversaire) et taux sans pseudo.
const _green = Color(0xFF16A34A);
const _red = Color(0xFFDC2626);

void main() {
  test('coéquipier (même équipe que le sud) : anneau vert', () {
    expect(coincheBidderRingColor(Seat.south), _green);
    expect(coincheBidderRingColor(Seat.north), _green);
  });

  test('adversaire : anneau rouge', () {
    expect(coincheBidderRingColor(Seat.west), _red);
    expect(coincheBidderRingColor(Seat.east), _red);
  });

  test('sans annonce : libellé neutre, sans pseudo', () {
    expect(coincheContractValueLabel(null), 'Aucune annonce');
  });

  test('avec annonce : taux et atout, sans pseudo', () {
    const contract = Contract(
      seat: Seat.west,
      value: 100,
      mode: CoincheSuit.deniers,
      multiplier: 1,
    );
    expect(
      coincheContractValueLabel(contract),
      'Actuel : 100 ${coincheSuitSymbol(CoincheSuit.deniers)}',
    );
  });

  testWidgets('badge adversaire : gradient rouge 3D', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CoincheBidderBadge(
            seat: Seat.west,
            avatarId: 'lion',
            name: 'Karim',
          ),
        ),
      ),
    );
    final box = tester.widget<Container>(
      find.byKey(const Key('coincheBidderRing')),
    );
    final gradient =
        (box.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors[1], _red);
  });

  testWidgets('badge coéquipier : gradient vert 3D', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CoincheBidderBadge(
            seat: Seat.north,
            avatarId: 'lion',
            name: 'Sami',
          ),
        ),
      ),
    );
    final box = tester.widget<Container>(
      find.byKey(const Key('coincheBidderRing')),
    );
    final gradient =
        (box.decoration! as BoxDecoration).gradient! as LinearGradient;
    expect(gradient.colors[1], _green);
  });
}
