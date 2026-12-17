import 'package:flutter/material.dart';

import '../../core/services/rewarded_video_service.dart';
import '../../core/strings.dart';
import '../../core/wallet/wallet_source.dart';
import '../../core/wallet/wallet_state.dart';

/// Écran « Gagner des pièces » (issue #1894) : une pub récompensée donne 30 pièces,
/// 15 pubs par jour au plus. La récompense est créditée par le serveur (callback AdMob),
/// jamais par cet écran.
class EarnCoinsScreen extends StatefulWidget {
  const EarnCoinsScreen({super.key, required this.wallet, this.watchAd});

  final WalletSource wallet;

  /// Lance la pub récompensée. Par défaut : le service partagé de l'application.
  final Future<bool> Function()? watchAd;

  @override
  State<EarnCoinsScreen> createState() => _EarnCoinsScreenState();
}

class _EarnCoinsScreenState extends State<EarnCoinsScreen> {
  late final Stream<WalletState> _stream = widget.wallet.watch();
  bool _busy = false;

  Future<void> _watch() async {
    setState(() => _busy = true);
    final watch = widget.watchAd ??
        () => RewardedVideoService.instance.watch(
              purpose: RewardedVideoPurpose.walletCoins,
            );
    final earned = await watch();
    if (!mounted) return;
    setState(() => _busy = false);
    if (!earned) {
      // maybeOf évite le crash sans ScaffoldMessenger (#1948).
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(Strings.walletNoAd)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(Strings.walletEarnTitle)),
      body: Center(
        child: StreamBuilder<WalletState>(
          stream: _stream,
          builder: (context, snapshot) {
            final state = snapshot.data ?? WalletState.empty;
            final used = state.adsTodayOn(parisDayKey(DateTime.now()));
            final limitReached = used >= kDailyAdLimit;
            final offline = state.fromCache;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$used/$kDailyAdLimit ${Strings.walletToday}',
                  key: const ValueKey('ads-counter'),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  key: const ValueKey('watch-ad'),
                  onPressed: limitReached || offline || _busy ? null : _watch,
                  child: Text('${Strings.walletWatchAd} (+$kAdRewardCoins)'),
                ),
                if (offline)
                  Text(
                    Strings.walletOffline,
                    key: const ValueKey('wallet-offline'),
                  ),
                if (limitReached) Text(Strings.walletLimitReached),
              ],
            );
          },
        ),
      ),
    );
  }
}
