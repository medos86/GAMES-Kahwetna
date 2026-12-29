import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/strings.dart';
import '../core/theme/comic_palette.dart';
import '../core/wallet/wallet_source.dart';
import '../core/wallet/wallet_state.dart';
import 'avatar_view.dart';
import 'pressable.dart';

/// Bloc identité du menu principal (issues #1960, #2141) : une carte « avatar + pseudo »,
/// puis en dessous une pastille « pièce + nombre + plus ». Deux zones tactiles distinctes,
/// d'au moins 48 px : la carte ouvre le Profil, les pièces ouvrent le Portefeuille.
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

  /// Pseudo affiché sur la carte. Null ou vide : carte masquée.
  final String? name;

  /// Identifiant de l'avatar, affiché avec le pseudo.
  final String? avatarId;

  /// Ouvre le Profil (tap sur l'avatar ou le pseudo).
  final VoidCallback? onProfileTap;

  /// Hauteur de la carte profil, alignée sur les boutons de l'en-tête.
  static const double height = 52;

  /// Hauteur de la pastille des pièces (cible tactile minimale).
  static const double coinsHeight = 48;

  /// Longueur maximale du pseudo affiché ; au-delà, « … » en fin.
  static const int maxNameLength = 14;

  /// Pseudo raccourci pour la carte. Vide si [raw] est vide ou blanc.
  static String shortName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.length <= maxNameLength) return trimmed;
    return '${trimmed.substring(0, maxNameLength)}…';
  }

  static BoxDecoration _case(double radius) => BoxDecoration(
        color: ComicPalette.paper,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: ComicPalette.ink, width: 3),
        boxShadow: const [
          BoxShadow(
            color: ComicPalette.ink,
            offset: Offset(3, 3),
            blurRadius: 0,
          ),
        ],
      );

  static Widget _label(String text, double size) => Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            text,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: 'Bangers',
              fontSize: size,
              height: 1,
              letterSpacing: 1,
              color: ComicPalette.ink,
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final source = wallet;
    if (source == null) return const SizedBox.shrink();
    return StreamBuilder<WalletState>(
      stream: source.watch(),
      builder: (context, snapshot) {
        // Erreur de lecture : le pseudo reste, le solde attend la nouvelle tentative.
        final state = snapshot.hasError ? null : snapshot.data;
        final amount = state == null ? '…' : '${state.balance}';
        final semantic =
            state == null ? '…' : '${state.balance} ${Strings.walletCoins}';
        final shown = shortName(name ?? '');
        final hasProfile = shown.isNotEmpty && onProfileTap != null;
        return Column(
          key: const ValueKey('profile-wallet-balance'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasProfile) ...[
              Pressable(
                key: const ValueKey('pill-profile'),
                semanticLabel: shown,
                onTap: onProfileTap!,
                pressedScale: 0.94,
                child: Container(
                  height: height,
                  padding: const EdgeInsets.fromLTRB(4, 0, 14, 0),
                  decoration: _case(height / 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AvatarView(
                        avatarId: avatarId ?? '',
                        size: 40,
                        semanticLabel: shown,
                      ),
                      const SizedBox(width: 8),
                      _label(shown.toUpperCase(), 22),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Pressable(
              key: const ValueKey('pill-coins'),
              semanticLabel: semantic,
              onTap: onTap,
              pressedScale: 0.92,
              child: Container(
                height: coinsHeight,
                padding: const EdgeInsets.fromLTRB(6, 0, 8, 0),
                decoration: _case(coinsHeight / 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/coin_bd.svg',
                      width: 32,
                      height: 32,
                      excludeFromSemantics: true,
                    ),
                    const SizedBox(width: 8),
                    _label(amount, 26),
                    const SizedBox(width: 10),
                    // « + » : montre que la pastille permet de gagner des pièces.
                    Container(
                      key: const ValueKey('pill-coins-add'),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: ComicPalette.yellow,
                        shape: BoxShape.circle,
                        border: Border.all(color: ComicPalette.ink, width: 2),
                      ),
                      child: const Icon(
                        Icons.add,
                        size: 20,
                        color: ComicPalette.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
