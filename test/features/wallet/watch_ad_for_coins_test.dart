import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/wallet/watch_ad_for_coins.dart';

Future<void> _tapWith(
  WidgetTester tester, {
  required bool limitReached,
  required Future<bool> Function() watchAd,
}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => ElevatedButton(
          key: const ValueKey('go'),
          onPressed: () => watchAdForCoins(
            context,
            limitReached: limitReached,
            watchAd: watchAd,
          ),
          child: const Text('go'),
        ),
      ),
    ),
  ));
  await tester.tap(find.byKey(const ValueKey('go')));
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('pub prête : elle se lance, pas de message', (tester) async {
    var watched = 0;
    await _tapWith(tester, limitReached: false, watchAd: () async {
      watched++;
      return true;
    });
    expect(watched, 1);
    expect(find.text(Strings.walletNoAd), findsNothing);
  });

  testWidgets('pas de pub : message « revenir plus tard »', (tester) async {
    await _tapWith(tester, limitReached: false, watchAd: () async => false);
    expect(find.text(Strings.walletNoAd), findsOneWidget);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  });

  testWidgets('limite du jour : aucune pub lancée', (tester) async {
    var watched = 0;
    await _tapWith(tester, limitReached: true, watchAd: () async {
      watched++;
      return true;
    });
    expect(watched, 0);
    expect(find.text(Strings.walletLimitReached), findsOneWidget);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  });

  test('la limite se calcule à partir des pubs du jour', () {
    final today = parisDayKey(DateTime.now());
    final full = WalletState(
      balance: 0,
      adsToday: kDailyAdLimit,
      lastAdDate: today,
    );
    expect(full.adsTodayOn(today) >= kDailyAdLimit, isTrue);
  });
}
