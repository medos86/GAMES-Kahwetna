import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/strings.dart';
import '../core/theme/comic_palette.dart';
import '../core/wallet/wallet_source.dart';
import '../core/wallet/wallet_state.dart';
import 'avatar_view.dart';
import 'pressable.dart';

/// Pastille du menu principal (issues #1960, #2141) : avatar + pseudo, puis pièce + nombre.
/// Deux zones tactiles : l'avatar/pseudo ouvre le Profil, les pièces ouvrent le Portefeuille.
/// Style BD (case crème, bordure d'encre, ombre décalée), à la hauteur des boutons de l'en-tête.
/// Sans [name] : seules les pièces sont affichées (comportement #1960).
class CoinBalancePill extends StatelessWidget {
  const CoinBalancePill({
    super.key,
    required this.onTap,
    this.wallet,
    this.name,
    this.avatarId,
    this.onProfileTap,
  });

  /// Ouvre le Portefeuille (tap sur les pièces).
  final VoidCallback onTap;

  /// Source du solde. Null : rien n'est affiché.
  final WalletSource? wallet;

  /// Pseudo affiché à gauche. Null ou vide : avatar et pseudo masqués.
  final String? name;

  /// Identifiant de l'avatar, affiché avec le pseudo.
  final String? avatarId;

  /// Ouvre le Profil (tap sur l'avatar ou le pseudo).
  final VoidCallback? onProfileTap;

  /// Hauteur alignée sur les boutons de l'en-tête (52 px).
  static const double height = 52;

  /// Longueur maximale du pseudo affiché ; au-delà, « … » en fin.
  static const int maxNameLength = 10;

  /// Pseudo raccourci pour la pastille. Vide si [raw] est vide ou blanc.
  static String shortName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.length <= maxNameLength) return trimmed;
    return '${trimmed.substring(0, maxNameLength)}…';
  }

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
        final shown = shortName(name ?? '');
        final hasProfile = shown.isNotEmpty && onProfileTap != null;
        return Container(
          key: const ValueKey('profile-wallet-balance'),
          height: height,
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
              if (hasProfile) ...[
                Flexible(
                  child: Pressable(
                    key: const ValueKey('pill-profile'),
                    semanticLabel: shown,
                    onTap: onProfileTap!,
                    pressedScale: 0.92,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 8, 0),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AvatarView(
                            avatarId: avatarId ?? '',
                            size: 38,
                            semanticLabel: shown,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                shown.toUpperCase(),
                                maxLines: 1,
                                softWrap: false,
                                style: const TextStyle(
                                  fontFamily: 'Bangers',
                                  fontSize: 20,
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
                  ),
                ),
                Container(
                  width: 2,
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  color: ComicPalette.ink,
                ),
              ],
              Pressable(
                semanticLabel: semantic,
                onTap: onTap,
                pressedScale: 0.92,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(hasProfile ? 8 : 6, 0, 16, 0),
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
              ),
            ],
          ),
        );
      },
    );
  }
}
