import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/wallet/wallet_badge.dart';

class _Wallet implements WalletSource {
  @override
  Stream<WalletState> watch() => Stream.value(
        const WalletState(balance: 99999, adsToday: 0),
      );
}

void main() {
  testWidgets('la pastille tient dans la place réservée au bandeau (#1909)',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: WalletBadge(source: _Wallet())),
      ),
    );
    await tester.pump();

    // Marge de la pastille dans le menu : 12 px à droite.
    final size = tester.getSize(find.byKey(const ValueKey('wallet-badge')));
    final width = size.width;
    expect(width + 12, lessThanOrEqualTo(kWalletBadgeReserve));
  });
}
