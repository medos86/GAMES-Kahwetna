import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/stats/game_record.dart';
import 'package:kahwetne/core/stats/game_stats_store.dart';
import 'package:kahwetne/core/wallet/wallet_ledger.dart';
import 'package:kahwetne/core/wallet/wallet_ledger_source.dart';
import 'package:kahwetne/core/wallet/wallet_source.dart';
import 'package:kahwetne/core/wallet/wallet_state.dart';
import 'package:kahwetne/features/stats/game_stats_screen.dart';
import 'package:kahwetne/features/wallet/wallet_screen.dart';
import 'package:kahwetne/features/menu/main_menu_screen.dart';
import 'package:kahwetne/features/settings/profile_screen.dart';
import 'package:kahwetne/features/settings/settings_screen.dart';
import 'package:kahwetne/widgets/comic/comic_back_leading.dart';
import 'package:kahwetne/widgets/comic/comic_backdrop.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #638 : le chip avatar ouvre seulement Profil ; Configuration ouvre les réglages.
/// Issue #636 : les réglages sont regroupés par thème dans des cases.
class _FakeWallet implements WalletSource {
  @override
  Stream<WalletState> watch() =>
      Stream.value(const WalletState(balance: 120, adsToday: 0));
}

class _EmptyLedger implements WalletLedgerSource {
  @override
  Stream<List<WalletLedgerEntry>> watch() => Stream.value(const []);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'kahwetne.profile.name': 'Sfaxi_Lion',
      'kahwetne.profile.avatarId': 'lion',
    });
  });

  testWidgets('l\'écran Profil affiche le pseudo, sans les réglages', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Sfaxi_Lion'), findsOneWidget);
    expect(find.text('AFFICHAGE'), findsNothing);
    expect(find.byType(ComicBackdrop), findsOneWidget);
  });

  testWidgets('indicateurs globaux et détail par jeu (#2328)', (tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    const store = SharedPreferencesGameStatsStore();
    for (final (game, won) in [('rami', true), ('ludo', false)]) {
      await store.append(
        GameRecord(
          game: game,
          playedAt: DateTime.utc(2026, 12, 1),
          won: won,
          score: 10,
        ),
      );
    }
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle();
    expect(find.text('50 %'), findsOneWidget);
    expect(find.text('1 gagnées sur 1'), findsOneWidget);
    expect(find.text('0 gagnées sur 1'), findsOneWidget);
    expect(find.byKey(const Key('profile-balance')), findsNothing);

    await tester.tap(find.byKey(const Key('profile-game-Rami')));
    await tester.pumpAndSettle();
    expect(find.byType(GameStatsScreen), findsOneWidget);
  });

  testWidgets('le solde s\'affiche et ouvre le portefeuille (#2328)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(wallet: _FakeWallet(), ledger: _EmptyLedger()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('120'), findsOneWidget);
    await tester.tap(find.byKey(const Key('profile-balance')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(WalletScreen), findsOneWidget);
  });

  testWidgets('la pastille du menu ouvre l\'écran Profil (#2328)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: MainMenuScreen(wallet: _FakeWallet())),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const ValueKey('pill-profile')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(ProfileScreen), findsOneWidget);
  });

  testWidgets('les réglages sont regroupés : Affichage est une case', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('AFFICHAGE'), findsOneWidget);
    expect(find.text('Sfaxi_Lion'), findsOneWidget);
  });

  testWidgets('retour depuis Profil ramène à l\'écran précédent', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
              ),
              child: const Text('menu'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ComicBackLeading));
    await tester.pumpAndSettle();
    expect(find.text('menu'), findsOneWidget);
  });
}
