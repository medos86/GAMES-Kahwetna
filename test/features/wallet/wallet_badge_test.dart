import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/wallet/wallet_badge.dart';

/// Source de test : on pousse les soldes à la main (#1893).
class _FakeWallet implements WalletSource {
  final _controller = StreamController<WalletState>.broadcast();

  void push(int balance) =>
      _controller.add(WalletState(balance: balance, adsToday: 0));

  @override
  Stream<WalletState> watch() => _controller.stream;
}

void main() {
  testWidgets('affiche le solde puis le met à jour en direct', (tester) async {
    final wallet = _FakeWallet();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: WalletBadge(source: wallet)),
    ));

    expect(find.byKey(const ValueKey('wallet-badge')), findsNothing);

    wallet.push(42);
    await tester.pump();
    expect(find.textContaining('42'), findsOneWidget);

    wallet.push(57);
    await tester.pump();
    expect(find.textContaining('57'), findsOneWidget);
    expect(find.textContaining('42'), findsNothing);
  });

  testWidgets('une erreur de lecture ne casse pas le menu', (tester) async {
    final controller = StreamController<WalletState>();
    final source = _ErrorWallet(controller);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: WalletBadge(source: source)),
    ));
    controller.addError(StateError('hors ligne'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('wallet-badge')), findsNothing);
  });
}

class _ErrorWallet implements WalletSource {
  _ErrorWallet(this._controller);
  final StreamController<WalletState> _controller;

  @override
  Stream<WalletState> watch() => _controller.stream;
}
