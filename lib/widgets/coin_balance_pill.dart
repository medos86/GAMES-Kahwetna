import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/strings.dart';
import '../core/theme/comic_palette.dart';
import '../core/wallet/wallet_source.dart';
import '../core/wallet/wallet_state.dart';
import 'pressable.dart';

/// Pastille de solde du menu principal (issue #1960) : une pièce et le nombre de pièces.
/// Style BD (case crème, bordure d'encre, ombre décalée), à la hauteur des boutons de l'en-tête.
/// Un tap ouvre le Portefeuille. La largeur vient du parent : le nombre se réduit s'il ne tient pas.
class CoinBalancePill extends StatelessWidget {
  const CoinBalancePill({super.key, required this.onTap, this.wallet});

  final VoidCallback onTap;

  /// Source du solde. Null : rien n'est affiché.
  final WalletSource? wallet;

  /// Hauteur alignée sur les boutons de l'en-tête (52 px).
  static const double height = 52;

  @override
  Widget build(BuildContext context) {
    final source = wallet;
    if (source == null) return const SizedBox.shrink();
    return StreamBuilder<WalletState>(
      stream: source.watch(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const SizedBox.shrink();
        final state = snapshot.data;
        final amount = state == null ? '…' : '${state.balance}';
        final semantic =
            state == null ? '…' : '${state.balance} ${Strings.walletCoins}';
        return Pressable(
          semanticLabel: semantic,
          onTap: onTap,
          pressedScale: 0.92,
          child: Container(
            key: const ValueKey('profile-wallet-balance'),
            height: height,
            padding: const EdgeInsets.fromLTRB(6, 0, 16, 0),
            decoration: BoxDecoration(
              color: ComicPalette.paper,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: ComicPalette.ink, width: 3),
              boxShadow: const [
                BoxShadow(
                  color: ComicPalette.ink,
                  offset: Offset(3, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(
                  'assets/icons/coin_bd.svg',
                  width: 38,
                  height: 38,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      amount,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 30,
                        height: 1,
                        letterSpacing: 1,
                        color: ComicPalette.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
