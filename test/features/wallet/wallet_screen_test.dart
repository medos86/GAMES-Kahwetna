// Tests de l'écran Portefeuille (issue #1934) : solde, pubs du jour, historique, gagner des pièces.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/strings.dart';
import 'package:kahwetne/core/wallet/wallet_ledger.dart';
import 'package:kahwetne/core/wallet/wallet_ledger_source.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/wallet/wallet_screen.dart';

class _Wallet implements WalletSource {
  _Wallet(this.state);
  final WalletState state;
  @override
  Stream<WalletState> watch() => Stream.value(state);
}

class _Ledger implements WalletLedgerSource {
  _Ledger(this.rows);
  final List<WalletLedgerEntry> rows;
  @override
  Stream<List<WalletLedgerEntry>> watch() => Stream.value(rows);
}

WalletLedgerEntry _ad(int at) => WalletLedgerEntry(
      type: WalletLedgerType.ad,
      amount: 30,
      balance: 30,
      createdAt: at,
    );

WalletLedgerEntry _entry(int at) => WalletLedgerEntry(
      type: WalletLedgerType.entry,
      amount: -10,
      balance: 20,
      createdAt: at,
      roomId: 'ROOM1',
    );

class _NeverLedger implements WalletLedgerSource {
  @override
  Stream<List<WalletLedgerEntry>> watch() => Stream.empty();
}

Future<void> _pump(
  WidgetTester tester, {
  WalletSource? wallet,
  WalletLedgerSource? ledger,
  bool settle = true,
  Future<bool> Function()? watchAd,
}) async {
  await tester.pumpWidget(MaterialApp(
    home: WalletScreen(wallet: wallet, ledger: ledger, watchAd: watchAd),
  ));
  // Un indicateur de chargement animé ne se stabilise jamais : on pompe une fois.
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

void main() {
  testWidgets('affiche le solde animé jusqu\'à sa valeur', (tester) async {
    await _pump(
      tester,
      wallet: _Wallet(const WalletState(balance: 120, adsToday: 0)),
      ledger: _Ledger(const []),
    );
    expect(find.text('120'), findsOneWidget);
  });

  testWidgets('affiche x/15 pubs du jour', (tester) async {
    final today = parisDayKey(DateTime.now());
    await _pump(
      tester,
      wallet: _Wallet(WalletState(balance: 0, adsToday: 4, lastAdDate: today)),
      ledger: _Ledger(const []),
    );
    expect(find.textContaining('4/$kDailyAdLimit'), findsOneWidget);
  });

  testWidgets('historique : gains et dépenses signés', (tester) async {
    await _pump(
      tester,
      wallet: _Wallet(const WalletState(balance: 20, adsToday: 0)),
      ledger: _Ledger([_ad(2000), _entry(1000)]),
    );
    expect(find.byKey(const ValueKey('wallet-ledger-row')), findsNWidgets(2));
    expect(find.text('+30'), findsOneWidget);
    expect(find.text('-10'), findsOneWidget);
  });

  testWidgets('historique vide : message d\'encouragement', (tester) async {
    await _pump(
      tester,
      wallet: _Wallet(WalletState.empty),
      ledger: _Ledger(const []),
    );
    expect(find.text(Strings.walletHistoryEmpty), findsOneWidget);
    expect(find.byKey(const ValueKey('wallet-ledger-row')), findsNothing);
  });

  testWidgets('Gagner des pièces lance la pub sans changer d\'écran',
      (tester) async {
    var watched = 0;
    await _pump(
      tester,
      wallet: _Wallet(WalletState.empty),
      ledger: _Ledger(const []),
      watchAd: () async {
        watched++;
        return true;
      },
    );
    await tester.tap(find.byKey(const ValueKey('wallet-earn-button')));
    await tester.pumpAndSettle();
    expect(watched, 1);
    expect(find.byType(WalletScreen), findsOneWidget);
  });

  testWidgets('Gagner des pièces : pas de pub prête, message simple',
      (tester) async {
    await _pump(
      tester,
      wallet: _Wallet(WalletState.empty),
      ledger: _Ledger(const []),
      watchAd: () async => false,
    );
    await tester.tap(find.byKey(const ValueKey('wallet-earn-button')));
    await tester.pump();
    await tester.pump();
    expect(find.text(Strings.walletNoAd), findsOneWidget);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  });

  testWidgets('hors ligne : message de connexion seul', (tester) async {
    await _pump(tester);
    expect(find.text(Strings.walletOffline), findsOneWidget);
    expect(find.byKey(const ValueKey('wallet-earn-button')), findsNothing);
  });

  testWidgets('historique en attente : chargement', (tester) async {
    await _pump(
      tester,
      wallet: _Wallet(WalletState.empty),
      ledger: _NeverLedger(),
      settle: false,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('type inconnu : libellé générique et montant', (tester) async {
    await _pump(
      tester,
      wallet: _Wallet(WalletState.empty),
      ledger: _Ledger([
        const WalletLedgerEntry(
          type: WalletLedgerType.other,
          amount: 5,
          balance: 5,
          createdAt: 1,
        ),
      ]),
    );
    expect(find.text('Opération'), findsOneWidget);
    expect(find.text('+5'), findsOneWidget);
  });

  testWidgets('flèche retour : écran précédent', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => WalletScreen(
                wallet: _Wallet(WalletState.empty),
                ledger: _Ledger(const []),
              ),
            ),
          ),
          child: const Text('ouvrir'),
        ),
      ),
    ));
    await tester.tap(find.text('ouvrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.text('ouvrir'), findsOneWidget);
  });

  test('la date de l\'historique tient sur deux chiffres par champ', () {
    expect(formatLedgerDate(DateTime(2026, 1, 5, 9, 3)), '05/01 09:03');
  });
}
