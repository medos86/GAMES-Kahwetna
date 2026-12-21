import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/wallet/wallet_source.dart';
import '../../core/wallet/wallet_state.dart';
import 'watch_ad_for_coins.dart';

/// Mes pièces sous mon avatar, en partie en ligne, avec « + » pour regarder une pub (#2149).
/// Seul mon solde est affiché : le solde de l'adversaire n'est pas lisible (règles Firestore).
class OwnCoinsBadge extends StatefulWidget {
  const OwnCoinsBadge({super.key, required this.wallet, this.watchAd});

  final WalletSource wallet;

  /// Pub récompensée (par défaut : le service partagé). Voir watchAdForCoins.
  final Future<bool> Function()? watchAd;

  @override
  State<OwnCoinsBadge> createState() => _OwnCoinsBadgeState();
}

class _OwnCoinsBadgeState extends State<OwnCoinsBadge> {
  late final Stream<WalletState> _stream = widget.wallet.watch();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<WalletState>(
      stream: _stream,
      builder: (context, snapshot) {
        final state = snapshot.data ?? WalletState.empty;
        final limitReached =
            state.adsTodayOn(parisDayKey(DateTime.now())) >= kDailyAdLimit;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${state.balance} ${Strings.walletCoins}',
              key: const ValueKey('own-coins'),
              style: const TextStyle(
                fontFamily: 'Bangers',
                fontSize: 14,
                color: ComicPalette.ink,
              ),
            ),
            const SizedBox(width: 4),
            GestureDetector(
              key: const ValueKey('own-earn-coins'),
              behavior: HitTestBehavior.opaque,
              onTap: () => watchAdForCoins(
                context,
                limitReached: limitReached,
                watchAd: widget.watchAd,
              ),
              child: const Icon(
                Icons.add_circle,
                size: 20,
                color: ComicPalette.gold,
              ),
            ),
          ],
        );
      },
    );
  }
}
