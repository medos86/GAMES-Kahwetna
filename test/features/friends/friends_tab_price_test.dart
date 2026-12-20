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

Future<void> _pump(WidgetTester tester, WalletSource wallet) async {
  final controller = StreamController<List<String>>();
  addTearDown(controller.close);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: FriendsTab(
          friends: controller.stream,
          onInvite: (_) {},
          wallet: wallet,
        ),
      ),
    ),
  );
  controller.add(['uid_a']);
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('affiche le prix d une partie à côté de Défier', (tester) async {
    await _pump(tester, _Wallet(50));
    expect(find.byKey(const Key('friend-invite')), findsOneWidget);
    expect(find.byKey(const Key('friend-cost')), findsOneWidget);
    expect(find.byKey(const Key('friend-watch-ad')), findsNothing);
  });

  testWidgets('solde insuffisant : propose de regarder une vidéo', (tester) async {
    await _pump(tester, _Wallet(3));
    expect(find.byKey(const Key('friend-cost')), findsOneWidget);
    expect(find.byKey(const Key('friend-watch-ad')), findsOneWidget);
  });

  testWidgets('sans solde, le bouton Défier reste seul', (tester) async {
    final controller = StreamController<List<String>>();
    addTearDown(controller.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FriendsTab(friends: controller.stream, onInvite: (_) {}),
        ),
      ),
    );
    controller.add(['uid_a']);
    await tester.pump();
    expect(find.byKey(const Key('friend-invite')), findsOneWidget);
    expect(find.byKey(const Key('friend-cost')), findsNothing);
  });
}
