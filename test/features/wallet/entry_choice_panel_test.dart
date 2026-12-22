// Choix d'objectif et de payeur avant une partie en ligne.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/wallet/entry_choice_panel.dart';
import 'package:kahwetne/widgets/comic_button.dart';

class _FakeWallet implements WalletSource {
  final _controller = StreamController<WalletState>.broadcast();

  void push(int balance) =>
      _controller.add(WalletState(balance: balance, adsToday: 0));

  @override
  Stream<WalletState> watch() => _controller.stream;
}

Future<void> _pump(
  WidgetTester tester,
  _FakeWallet wallet,
  List<EntryChoice> confirmed,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: EntryChoicePanel(
          gameId: 'chkobba',
          wallet: wallet,
          onConfirm: confirmed.add,
        ),
      ),
    ),
  );
  wallet.push(50);
  await tester.pump();
}

void main() {
  testWidgets('par défaut 11 pts, je paie tout : 20 pièces', (tester) async {
    final confirmed = <EntryChoice>[];
    await _pump(tester, _FakeWallet(), confirmed);

    expect(find.textContaining('20'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('play-online')));
    expect(confirmed.single.target, 11);
    expect(confirmed.single.payAll, isTrue);
  });

  testWidgets('chacun sa part : 10 pièces', (tester) async {
    final confirmed = <EntryChoice>[];
    await _pump(tester, _FakeWallet(), confirmed);

    await tester.tap(find.byKey(const ValueKey('pay-share')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('play-online')));
    expect(confirmed.single.payAll, isFalse);
  });

  testWidgets('choisir 21 pts, chacun sa part : 20 pièces', (tester) async {
    final confirmed = <EntryChoice>[];
    await _pump(tester, _FakeWallet(), confirmed);

    await tester.tap(find.byKey(const ValueKey('pay-share')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('target-21')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('play-online')));
    expect(confirmed.single.target, 21);
    expect(confirmed.single.payAll, isFalse);
  });

  testWidgets('je paie tout : le coût double, jeu envoyé avec payAll', (
    tester,
  ) async {
    final confirmed = <EntryChoice>[];
    await _pump(tester, _FakeWallet(), confirmed);

    await tester.tap(find.byKey(const ValueKey('pay-all')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('play-online')));
    expect(confirmed.single.target, 11);
    expect(confirmed.single.payAll, isTrue);
  });

  testWidgets('je paie tout avec solde insuffisant propose une pub', (
    tester,
  ) async {
    final wallet = _FakeWallet();
    final confirmed = <EntryChoice>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EntryChoicePanel(
            gameId: 'chkobba',
            wallet: wallet,
            onConfirm: confirmed.add,
          ),
        ),
      ),
    );
    wallet.push(15);
    await tester.pump();

    await tester.tap(find.byKey(const ValueKey('pay-all')));
    await tester.pump();
    expect(find.byKey(const ValueKey('play-online')), findsNothing);
    expect(find.byKey(const ValueKey('watch-for-coins')), findsOneWidget);
    expect(confirmed, isEmpty);
    expect(find.byType(ComicButton), findsWidgets);
  });
}
