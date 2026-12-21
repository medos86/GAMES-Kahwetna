// Mes pièces sous mon score Domino en ligne (#2149).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/menu/menu_models.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/domino/domino_controller.dart';
import 'package:kahwetne/features/domino/domino_screen.dart';

class _Wallet implements WalletSource {
  _Wallet(this.balance);
  final int balance;
  @override
  Stream<WalletState> watch() =>
      Stream.value(WalletState(balance: balance, adsToday: 0));
}

void main() {
  testWidgets('mes pièces s affichent quand un portefeuille est fourni',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      home: DominoScreen(
        difficulty: Difficulty.facile,
        targetScore: 50,
        mode: DominoMode.defi,
        wallet: _Wallet(42),
      ),
    ));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const ValueKey('own-coins')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
