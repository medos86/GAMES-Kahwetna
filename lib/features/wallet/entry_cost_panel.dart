import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/theme/comic_palette.dart';
import '../../core/wallet/wallet_source.dart';
import '../../core/wallet/wallet_state.dart';
import '../../widgets/comic_button.dart';
import 'watch_ad_for_coins.dart';

/// Avant une partie en ligne (issue #1895) : coût, solde, puis « Jouer ».
/// Si le solde ne suffit pas, le bouton propose de regarder une pub à la place.
class EntryCostPanel extends StatefulWidget {
  const EntryCostPanel({
    super.key,
    required this.wallet,
    required this.onPlay,
    this.watchAd,
    this.cost = kEntryCostCoins,
  });

  final WalletSource wallet;
  final VoidCallback onPlay;

  /// Montant à payer (une part, ou deux si l'invitant paie tout). Défaut : 10 pièces.
  final int cost;

  /// Pub récompensée (par défaut : le service partagé). Voir watchAdForCoins.
  final Future<bool> Function()? watchAd;

  @override
  State<EntryCostPanel> createState() => _EntryCostPanelState();
}

class _EntryCostPanelState extends State<EntryCostPanel> {
  static const _textStyle = TextStyle(
    fontFamily: 'Nunito',
    fontSize: 17,
    fontWeight: FontWeight.w800,
    color: ComicPalette.ink,
  );

  late final Stream<WalletState> _stream = widget.wallet.watch();

  void _watchAd(WalletState state) {
    final limitReached =
        state.adsTodayOn(parisDayKey(DateTime.now())) >= kDailyAdLimit;
    watchAdForCoins(
      context,
      limitReached: limitReached,
      watchAd: widget.watchAd,
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<WalletState>(
      stream: _stream,
      builder: (context, snapshot) {
        final state = snapshot.data ?? WalletState.empty;
        final balance = state.balance;
        final enough = balance >= widget.cost;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${Strings.walletCostLabel} '
              '${widget.cost} ${Strings.walletCoins}',
              key: const ValueKey('entry-cost'),
              textAlign: TextAlign.center,
              style: _textStyle,
            ),
            const SizedBox(height: 6),
            Text(
              '${Strings.walletYourBalance} $balance ${Strings.walletCoins}',
              key: const ValueKey('entry-balance'),
              textAlign: TextAlign.center,
              style: _textStyle,
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.center,
              child: enough
                  ? ComicButton(
                      key: const ValueKey('play-online'),
                      label: Strings.walletPlayOnline,
                      onPressed: widget.onPlay,
                    )
                  : ComicButton(
                      key: const ValueKey('watch-for-coins'),
                      label: Strings.walletWatchAd,
                      variant: ComicButtonVariant.white,
                      onPressed: () => _watchAd(state),
                    ),
            ),
          ],
        );
      },
    );
  }
}
