import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/wallet/entry_cost_panel.dart';
import 'package:kahwetne/widgets/comic_button.dart';

class _FakeWallet implements WalletSource {
  final _controller = StreamController<WalletState>.broadcast();

  void push(int balance) =>
      _controller.add(WalletState(balance: balance, adsToday: 0));

  @override
  Stream<WalletState> watch() => _controller.stream;
}

void main() {
  testWidgets('bouton Jouer si le solde suffit', (tester) async {
    final wallet = _FakeWallet();
    var played = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EntryCostPanel(wallet: wallet, onPlay: () => played++),
      ),
    ));
    wallet.push(25);
    await tester.pump();

    expect(find.textContaining('25'), findsOneWidget);
    expect(find.byKey(const ValueKey('watch-for-coins')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('play-online')));
    expect(played, 1);
  });

  testWidgets('pub à la place si le solde manque', (tester) async {
    final wallet = _FakeWallet();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EntryCostPanel(wallet: wallet, onPlay: () {}),
      ),
    ));
    wallet.push(5);
    await tester.pump();

    expect(find.byKey(const ValueKey('play-online')), findsNothing);
    expect(find.byKey(const ValueKey('watch-for-coins')), findsOneWidget);
    expect(find.textContaining('$kEntryCostCoins'), findsOneWidget);
  });

  testWidgets('pub lancée directement depuis le panneau, sans écran',
      (tester) async {
    final wallet = _FakeWallet();
    var watched = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EntryCostPanel(
          wallet: wallet,
          onPlay: () {},
          watchAd: () async {
            watched++;
            return true;
          },
        ),
      ),
    ));
    wallet.push(5);
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('watch-for-coins')));
    await tester.pump();
    expect(watched, 1);
    expect(find.byType(EntryCostPanel), findsOneWidget);
  });

  testWidgets('style BD : boutons ComicButton et police Nunito (#2116)',
      (tester) async {
    final wallet = _FakeWallet();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: EntryCostPanel(wallet: wallet, onPlay: () {}),
      ),
    ));
    wallet.push(25);
    await tester.pump();

    expect(find.byType(ComicButton), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
    final cost = tester.widget<Text>(find.byKey(const ValueKey('entry-cost')));
    expect(cost.style?.fontFamily, 'Nunito');

    wallet.push(5);
    await tester.pump();
    expect(find.byType(ComicButton), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });
}
