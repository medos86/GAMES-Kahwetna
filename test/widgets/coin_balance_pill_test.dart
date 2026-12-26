// Tests de la pastille de solde du menu principal (issue #1960).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/widgets/coin_balance_pill.dart';

class _FakeWallet implements WalletSource {
  _FakeWallet(this.balance);
  final int balance;
  @override
  Stream<WalletState> watch() =>
      Stream.value(WalletState(balance: balance, adsToday: 0));
}

class _NeverWallet implements WalletSource {
  @override
  Stream<WalletState> watch() => Stream.empty();
}

class _ErrorWallet implements WalletSource {
  @override
  Stream<WalletState> watch() => Stream.error(StateError('hors ligne'));
}

Widget _host(Widget child) {
  return MaterialApp(
    home: Scaffold(
      body: Row(children: [Expanded(child: child)]),
    ),
  );
}

void main() {
  testWidgets('affiche le nombre de pièces', (tester) async {
    await tester.pumpWidget(
      _host(CoinBalancePill(wallet: _FakeWallet(120), onTap: () {})),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('profile-wallet-balance')),
      findsOneWidget,
    );
    expect(find.text('120'), findsOneWidget);
  });

  testWidgets('sans portefeuille, rien n\'est affiché', (tester) async {
    await tester.pumpWidget(_host(CoinBalancePill(onTap: () {})));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-wallet-balance')), findsNothing);
  });

  testWidgets('un tap appelle onTap (ouvre le Portefeuille)', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(CoinBalancePill(wallet: _FakeWallet(5), onTap: () => taps++)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    expect(taps, 1);
  });

  testWidgets('solde pas encore lu : affiche « … »', (tester) async {
    await tester.pumpWidget(
      _host(CoinBalancePill(wallet: _NeverWallet(), onTap: () {})),
    );
    await tester.pump();
    expect(find.text('…'), findsOneWidget);
  });

  testWidgets('erreur de lecture : pas de pastille', (tester) async {
    await tester.pumpWidget(
      _host(CoinBalancePill(wallet: _ErrorWallet(), onTap: () {})),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-wallet-balance')), findsNothing);
  });

  testWidgets('gros solde : pas de débordement', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      _host(CoinBalancePill(wallet: _FakeWallet(999999), onTap: () {})),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  // Régression #1960 : à côté des deux boutons de l'en-tête, le nombre reste entier.
  testWidgets('menu étroit : solde entier (#1960)', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: CoinBalancePill(
                    wallet: _FakeWallet(1250),
                    onTap: () {},
                  ),
                ),
              ),
              const SizedBox(width: 52, height: 52),
              const SizedBox(width: 10),
              const SizedBox(width: 52, height: 52),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final pill = tester.getRect(
      find.byKey(const ValueKey('profile-wallet-balance')),
    );
    final label = tester.getRect(find.text('1250'));
    expect(label.left, greaterThanOrEqualTo(pill.left));
    expect(label.right, lessThanOrEqualTo(pill.right));
    expect(pill.right, lessThanOrEqualTo(360 - 52 - 10 - 52));
  });

  group('avatar et pseudo (#2141)', () {
    testWidgets('affiche le pseudo et ouvre le Profil', (tester) async {
      var profileTaps = 0;
      var walletTaps = 0;
      await tester.pumpWidget(
        _host(
          CoinBalancePill(
            wallet: _FakeWallet(42),
            name: 'Sfaxi',
            avatarId: 'lion',
            onProfileTap: () => profileTaps++,
            onTap: () => walletTaps++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('SFAXI'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('pill-profile')));
      expect(profileTaps, 1);
      expect(walletTaps, 0);
      await tester.tap(find.text('42'));
      expect(walletTaps, 1);
      expect(profileTaps, 1);
    });

    testWidgets('pseudo vide : pas de zone profil', (tester) async {
      await tester.pumpWidget(
        _host(
          CoinBalancePill(
            wallet: _FakeWallet(7),
            name: '   ',
            avatarId: 'lion',
            onProfileTap: () {},
            onTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pill-profile')), findsNothing);
      expect(find.text('7'), findsOneWidget);
    });

    testWidgets('sans onProfileTap : pas de zone profil', (tester) async {
      await tester.pumpWidget(
        _host(
          CoinBalancePill(
            wallet: _FakeWallet(7),
            name: 'Sfaxi',
            avatarId: 'lion',
            onTap: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('pill-profile')), findsNothing);
    });

    testWidgets('pièces sous le profil, cibles de 48 px et bouton plus', (
      tester,
    ) async {
      var walletTaps = 0;
      await tester.pumpWidget(
        _host(
          CoinBalancePill(
            wallet: _FakeWallet(0),
            name: 'Medos Besbes',
            avatarId: 'lion',
            onProfileTap: () {},
            onTap: () => walletTaps++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final profile = tester.getRect(
        find.byKey(const ValueKey('pill-profile')),
      );
      final coins = tester.getRect(find.byKey(const ValueKey('pill-coins')));
      expect(coins.top, greaterThanOrEqualTo(profile.bottom + 8));
      expect(profile.height, greaterThanOrEqualTo(48));
      expect(coins.height, greaterThanOrEqualTo(48));
      await tester.tap(find.byKey(const ValueKey('pill-coins-add')));
      expect(walletTaps, 1);
    });

    test('shortName tronque les pseudos longs et garde les courts', () {
      expect(CoinBalancePill.shortName('  Sfaxi  '), 'Sfaxi');
      expect(CoinBalancePill.shortName(''), '');
      expect(CoinBalancePill.shortName('   '), '');
      expect(CoinBalancePill.shortName('0123456789'), '0123456789');
      expect(CoinBalancePill.shortName('Sfaxi_Lion_2026'), 'Sfaxi_Lion_202…');
      expect(CoinBalancePill.shortName('Medos Besbes'), 'Medos Besbes');
    });
  });
}
