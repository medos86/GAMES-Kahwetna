// La liste Amis affiche le coût du dernier choix, pas un prix fixe.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../lib/core/wallet/wallet_source.dart';
import '../../../lib/core/wallet/wallet_state.dart';
import '../../../lib/features/friends/friends_tab.dart';

class _Wallet implements WalletSource {
  _Wallet(this.balance);
  final int balance;
  @override
  Stream<WalletState> watch() =>
      Stream.value(WalletState(balance: balance, adsToday: 0));
}

Future<void> _pump(WidgetTester tester, {int? entryCost}) async {
  final controller = StreamController<List<String>>();
  addTearDown(controller.close);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: FriendsTab(
          friends: controller.stream,
          onInvite: (_) {},
          wallet: _Wallet(50),
          entryCost: entryCost,
        ),
      ),
    ),
  );
  controller.add(['uid_a']);
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('sans choix : 10 pièces affichées', (tester) async {
    await _pump(tester);
    final text = tester.widget<Text>(find.byKey(const Key('friend-cost')));
    expect(text.data, contains('10'));
  });

  testWidgets('après un choix à 20 pièces, le coût affiché est 20',
      (tester) async {
    await _pump(tester, entryCost: 20);
    final text = tester.widget<Text>(find.byKey(const Key('friend-cost')));
    expect(text.data, contains('20'));
  });
}
