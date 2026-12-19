import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/wallet/wallet_ledger.dart';
import '../../core/wallet/wallet_ledger_source.dart';
import '../../core/wallet/wallet_source.dart';
import '../../core/wallet/wallet_state.dart';
import '../../widgets/comic/comic_gradient_backdrop.dart';
import '../../widgets/pressable.dart';
import 'watch_ad_for_coins.dart';

/// Écran Portefeuille (issue #1934) : solde animé, pubs du jour, historique des pièces,
/// et un bouton pour gagner des pièces. Ouvert par un tap sur le bloc profil du menu.
class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key, this.wallet, this.ledger, this.watchAd});

  /// Solde en direct. Null : joueur hors ligne, l'écran invite à se connecter.
  final WalletSource? wallet;

  /// Historique en direct. Par défaut : le réel (Firestore).
  final WalletLedgerSource? ledger;

  /// Pub récompensée (tests). Par défaut : le service partagé.
  final Future<bool> Function()? watchAd;

  @override
  Widget build(BuildContext context) {
    final source = wallet;
    return Scaffold(
      backgroundColor: ComicPalette.paper,
      body: ComicGradientBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const _WalletHeader(),
              Expanded(
                child: source == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            Strings.walletOffline,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 18,
                              color: ComicPalette.ink,
                            ),
                          ),
                        ),
                      )
                    : _WalletBody(
                        wallet: source,
                        ledger: ledger ?? liveWalletLedgerSource(),
                        watchAd: watchAd,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WalletHeader extends StatelessWidget {
  const _WalletHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          Pressable(
            semanticLabel: Strings.menuBackToGames,
            onTap: () => Navigator.of(context).maybePop(),
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ComicPalette.yellow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ComicPalette.ink, width: 3),
                boxShadow: const [
                  BoxShadow(color: ComicPalette.ink, offset: Offset(3, 3)),
                ],
              ),
              child: const Icon(Icons.arrow_back, color: ComicPalette.ink),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            Strings.walletScreenTitle,
            style: const TextStyle(
              fontFamily: 'Bangers',
              fontSize: 34,
              letterSpacing: 1.5,
              color: ComicPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletBody extends StatelessWidget {
  const _WalletBody({
    required this.wallet,
    required this.ledger,
    this.watchAd,
  });

  final WalletSource wallet;
  final WalletLedgerSource ledger;
  final Future<bool> Function()? watchAd;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        StreamBuilder<WalletState>(
          stream: wallet.watch(),
          builder: (context, snapshot) {
            final state = snapshot.data ?? WalletState.empty;
            return Column(
              children: [
                _BalanceCard(state: state),
                const SizedBox(height: 16),
                _EarnButton(state: state, watchAd: watchAd),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        Text(
          Strings.walletHistoryTitle,
          style: const TextStyle(
            fontFamily: 'Bangers',
            fontSize: 26,
            letterSpacing: 1.2,
            color: ComicPalette.ink,
          ),
        ),
        const SizedBox(height: 8),
        StreamBuilder<List<WalletLedgerEntry>>(
          stream: ledger.watch(),
          builder: (context, snapshot) {
            final rows = snapshot.data;
            if (rows == null) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (rows.isEmpty) {
              return const _EmptyHistory();
            }
            return Column(
              children: [for (final row in rows) _LedgerRow(entry: row)],
            );
          },
        ),
      ],
    );
  }
}

/// Solde qui compte jusqu'à sa valeur. Sans animation si l'appareil demande de réduire les animations.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.state});

  final WalletState state;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final today = state.adsTodayOn(parisDayKey(DateTime.now()));
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: ComicPalette.paper,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: ComicPalette.ink, width: 3),
        boxShadow: const [
          BoxShadow(color: ComicPalette.ink, offset: Offset(5, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            Strings.walletBalanceTitle,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              color: ComicPalette.ink,
            ),
          ),
          TweenAnimationBuilder<int>(
            key: const ValueKey('wallet-balance-value'),
            tween: IntTween(begin: 0, end: state.balance),
            duration:
                reduce ? Duration.zero : const Duration(milliseconds: 600),
            builder: (context, value, _) => Row(
              children: [
                Text(
                  '$value',
                  style: const TextStyle(
                    fontFamily: 'Bangers',
                    fontSize: 56,
                    height: 1,
                    color: ComicPalette.ink,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  Strings.walletCoins,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    color: ComicPalette.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$today/$kDailyAdLimit ${Strings.walletToday}',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: ComicPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bouton jaune BD qui ouvre « Gagner des pièces » (vidéos récompensées).
class _EarnButton extends StatelessWidget {
  const _EarnButton({required this.state, this.watchAd});

  final WalletState state;
  final Future<bool> Function()? watchAd;

  @override
  Widget build(BuildContext context) {
    final limitReached =
        state.adsTodayOn(parisDayKey(DateTime.now())) >= kDailyAdLimit;
    return Pressable(
      key: const ValueKey('wallet-earn-button'),
      semanticLabel: Strings.walletEarnTitle,
      onTap: () => watchAdForCoins(
        context,
        limitReached: limitReached,
        watchAd: watchAd,
      ),
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ComicPalette.yellow,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: ComicPalette.ink, width: 3),
          boxShadow: const [
            BoxShadow(color: ComicPalette.ink, offset: Offset(4, 4)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.ondemand_video, color: ComicPalette.ink),
            const SizedBox(width: 8),
            Text(
              Strings.walletEarnTitle,
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 24,
                letterSpacing: 1.2,
                color: ComicPalette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        Strings.walletHistoryEmpty,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontWeight: FontWeight.w700,
          color: ComicPalette.ink,
        ),
      ),
    );
  }
}

/// Une ligne d'historique : type, date, montant signé (vert pour un gain, rouge pour une dépense).
class _LedgerRow extends StatelessWidget {
  const _LedgerRow({required this.entry});

  final WalletLedgerEntry entry;

  @override
  Widget build(BuildContext context) {
    final gain = entry.isGain;
    final label = switch (entry.type) {
      WalletLedgerType.ad => Strings.walletHistoryAd,
      WalletLedgerType.entry => Strings.walletHistoryEntry,
      WalletLedgerType.other => Strings.walletHistoryOther,
    };
    final sign = gain ? '+' : '';
    return Container(
      key: const ValueKey('wallet-ledger-row'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: ComicPalette.paper,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ComicPalette.ink, width: 2),
      ),
      child: Row(
        children: [
          Icon(
            entry.type == WalletLedgerType.ad
                ? Icons.ondemand_video
                : Icons.sports_esports,
            color: ComicPalette.ink,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ComicPalette.ink,
                  ),
                ),
                Text(
                  formatLedgerDate(
                    DateTime.fromMillisecondsSinceEpoch(entry.createdAt),
                  ),
                  style: const TextStyle(fontSize: 12, color: ComicPalette.ink),
                ),
              ],
            ),
          ),
          Text(
            '$sign${entry.amount}',
            style: TextStyle(
              fontFamily: 'Bangers',
              fontSize: 24,
              color: gain ? ComicPalette.panelGreen : ComicPalette.dangerRed,
            ),
          ),
        ],
      ),
    );
  }
}

/// Date lisible « 17/12 11:32 », sans dépendance de format.
String formatLedgerDate(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
}
