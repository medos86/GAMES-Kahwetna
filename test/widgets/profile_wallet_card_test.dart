// Tests du bloc profil + solde (issue #1934).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/widgets/profile_wallet_card.dart';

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

Widget _host(Widget child) =>
    MaterialApp(home: Scaffold(body: Row(children: [Expanded(child: child)])));

void main() {
  testWidgets('affiche le pseudo et le solde de pièces', (tester) async {
    await tester.pumpWidget(_host(ProfileWalletCard(
      name: 'Sfaxi_Lion',
      avatarId: 'lion',
      wallet: _FakeWallet(120),
      onTap: () {},
    )));
    await tester.pumpAndSettle();
    expect(find.text('SFAXI_LION'), findsWidgets);
    expect(
      find.byKey(const ValueKey('profile-wallet-balance')),
      findsOneWidget,
    );
    expect(find.textContaining('120'), findsOneWidget);
  });

  testWidgets('sans portefeuille, seul le profil est affiché', (tester) async {
    await tester.pumpWidget(_host(ProfileWalletCard(
      name: 'Sfaxi_Lion',
      avatarId: 'lion',
      onTap: () {},
    )));
    await tester.pumpAndSettle();
    expect(find.text('SFAXI_LION'), findsWidgets);
    expect(find.byKey(const ValueKey('profile-wallet-balance')), findsNothing);
  });

  testWidgets('un tap appelle onTap (ouvre le Portefeuille)', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(ProfileWalletCard(
      name: 'Sfaxi_Lion',
      avatarId: 'lion',
      wallet: _FakeWallet(5),
      onTap: () => taps++,
    )));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SFAXI_LION').first);
    expect(taps, 1);
  });

  testWidgets('solde pas encore lu : affiche « … »', (tester) async {
    await tester.pumpWidget(_host(ProfileWalletCard(
      name: 'Sfaxi_Lion',
      avatarId: 'lion',
      wallet: _NeverWallet(),
      onTap: () {},
    )));
    await tester.pump();
    expect(find.text('…'), findsOneWidget);
  });

  testWidgets('erreur de lecture : pas de pastille', (tester) async {
    await tester.pumpWidget(_host(ProfileWalletCard(
      name: 'Sfaxi_Lion',
      avatarId: 'lion',
      wallet: _ErrorWallet(),
      onTap: () {},
    )));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('profile-wallet-balance')), findsNothing);
    expect(find.text('SFAXI_LION'), findsWidgets);
  });

  testWidgets('pseudo long : pas de débordement', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(_host(ProfileWalletCard(
      name: 'Chkobba_Champion_Ultime',
      avatarId: 'lion',
      wallet: _FakeWallet(99999),
      onTap: () {},
    )));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  // Régression #1956 : sur un écran étroit, comme dans l'en-tête du menu
  // (carte dans un Expanded, deux boutons de 52 px à droite), le solde reste entier.
  testWidgets('menu étroit : solde entier (#1956)', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              Expanded(
                child: ProfileWalletCard(
                  name: 'Sfaxi_Lion',
                  avatarId: 'lion',
                  wallet: _FakeWallet(1250),
                  onTap: () {},
                ),
              ),
              const SizedBox(width: 10),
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
    final label = tester.getRect(find.textContaining('1250'));
    expect(label.left, greaterThanOrEqualTo(pill.left));
    expect(label.right, lessThanOrEqualTo(pill.right));
    expect(pill.right, lessThanOrEqualTo(360 - 52 - 10 - 52));
  });
}
