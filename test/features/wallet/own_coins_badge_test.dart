// Mes pièces en partie en ligne : solde affiché, « + » lance la pub.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/core/wallet/wallet_source.dart';
import '../../../lib/core/wallet/wallet_state.dart';
import '../../../lib/features/wallet/own_coins_badge.dart';

class _Wallet implements WalletSource {
  _Wallet(this.balance);
  final int balance;
  @override
  Stream<WalletState> watch() =>
      Stream.value(WalletState(balance: balance, adsToday: 0));
}

void main() {
  testWidgets('affiche mon solde', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: OwnCoinsBadge(wallet: _Wallet(42))),
    ));
    await tester.pump();
    await tester.pump();

    final text = tester.widget<Text>(find.byKey(const ValueKey('own-coins')));
    expect(text.data, contains('42'));
  });

  testWidgets('le + lance la pub quand la limite n est pas atteinte',
      (tester) async {
    var watched = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: OwnCoinsBadge(
          wallet: _Wallet(5),
          watchAd: () async {
            watched++;
            return false;
          },
        ),
      ),
    ));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('own-earn-coins')));
    await tester.pump();
    await tester.pump();
    expect(watched, 1);
  });
}
