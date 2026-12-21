// La liste Amis affiche le coût du dernier choix, pas un prix fixe.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/friends/friends_tab.dart';

class _FakeWallet implements WalletSource {
  final _controller = StreamController<WalletState>.broadcast();

  void push(int balance) =>
      _controller.add(WalletState(balance: balance, adsToday: 0));

  @override
  Stream<WalletState> watch() => _controller.stream;
}

void main() {
  testWidgets('sans choix : 10 pièces affichées', (tester) async {
    final wallet = _FakeWallet();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FriendsTab(
          friends: Stream.value(['bob']),
          onInvite: (_) {},
          wallet: wallet,
        ),
      ),
    ));
    wallet.push(50);
    await tester.pump();
    await tester.pump();

    final text = tester.widget<Text>(find.byKey(const Key('friend-cost')));
    expect(text.data, contains('10'));
  });

  testWidgets('après un choix à 20 pièces, le coût affiché est 20', (tester) async {
    final wallet = _FakeWallet();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: FriendsTab(
          friends: Stream.value(['bob']),
          onInvite: (_) {},
          wallet: wallet,
          entryCost: 20,
        ),
      ),
    ));
    wallet.push(50);
    await tester.pump();
    await tester.pump();

    final text = tester.widget<Text>(find.byKey(const Key('friend-cost')));
    expect(text.data, contains('20'));
  });
}
