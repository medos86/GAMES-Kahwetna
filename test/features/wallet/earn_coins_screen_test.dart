import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/wallet/earn_coins_screen.dart';

class _FakeWallet implements WalletSource {
  final _controller = StreamController<WalletState>.broadcast();

  void push(WalletState state) => _controller.add(state);

  @override
  Stream<WalletState> watch() => _controller.stream;
}

WalletState _withAds(int ads) => WalletState(
      balance: 100,
      adsToday: ads,
      lastAdDate: parisDayKey(DateTime.now()),
    );

ElevatedButton _watchButton(WidgetTester tester) =>
    tester.widget<ElevatedButton>(find.byKey(const ValueKey('watch-ad')));

void main() {
  testWidgets('affiche le compteur X/10 et lance la pub', (tester) async {
    final wallet = _FakeWallet();
    var watched = 0;
    await tester.pumpWidget(MaterialApp(
      home: EarnCoinsScreen(
        wallet: wallet,
        watchAd: () async {
          watched++;
          return true;
        },
      ),
    ));
    wallet.push(_withAds(3));
    await tester.pump();

    expect(find.textContaining('3/$kDailyAdLimit'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('watch-ad')));
    await tester.pump();
    expect(watched, 1);
  });

  testWidgets('bouton désactivé à 10/10', (tester) async {
    final wallet = _FakeWallet();
    await tester.pumpWidget(MaterialApp(
      home: EarnCoinsScreen(wallet: wallet, watchAd: () async => true),
    ));
    wallet.push(_withAds(kDailyAdLimit));
    await tester.pump();

    final button = _watchButton(tester);
    expect(button.onPressed, isNull);
    expect(
      find.textContaining('$kDailyAdLimit/$kDailyAdLimit'),
      findsOneWidget,
    );
  });

  testWidgets('un compteur d\'hier ne bloque pas aujourd\'hui', (tester) async {
    final wallet = _FakeWallet();
    await tester.pumpWidget(MaterialApp(
      home: EarnCoinsScreen(wallet: wallet, watchAd: () async => true),
    ));
    wallet.push(
      const WalletState(balance: 0, adsToday: 10, lastAdDate: '1999-01-01'),
    );
    await tester.pump();

    expect(find.textContaining('0/$kDailyAdLimit'), findsOneWidget);
    final button = _watchButton(tester);
    expect(button.onPressed, isNotNull);
  });

  testWidgets('hors connexion : message et bouton désactivé', (tester) async {
    final wallet = _FakeWallet();
    await tester.pumpWidget(MaterialApp(
      home: EarnCoinsScreen(wallet: wallet, watchAd: () async => true),
    ));
    wallet.push(
      const WalletState(balance: 30, adsToday: 1, fromCache: true),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey('wallet-offline')), findsOneWidget);
    expect(_watchButton(tester).onPressed, isNull);
  });

  testWidgets(
    'pub non vue sans ScaffoldMessenger ne plante pas (#1948)',
    (tester) async {
      final wallet = _FakeWallet();
      await tester.pumpWidget(
        Localizations(
          locale: const Locale('en'),
          delegates: const [
            DefaultMaterialLocalizations.delegate,
            DefaultWidgetsLocalizations.delegate,
          ],
          child: MediaQuery(
            data: const MediaQueryData(),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: EarnCoinsScreen(
                wallet: wallet,
                watchAd: () async => false,
              ),
            ),
          ),
        ),
      );
      wallet.push(_withAds(0));
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('watch-ad')));
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
    },
  );
}
