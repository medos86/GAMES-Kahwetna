import 'package:flutter/material.dart';

import '../core/strings.dart';
import '../core/theme/comic_palette.dart';
import '../core/wallet/wallet_source.dart';
import '../core/wallet/wallet_state.dart';
import 'avatar_view.dart';
import 'pressable.dart';

/// Bloc unique « avatar + pseudo + solde » du menu principal (issue #1934).
/// Remplace la pastille profil et la pastille de solde séparées.
/// Un tap ouvre le Portefeuille (et non plus le changement d'avatar, accessible dans Paramètres).
/// La largeur est fournie par le parent (Expanded dans l'en-tête) : le solde ne doit jamais
/// être coupé, il se réduit à la place (#1956).
class ProfileWalletCard extends StatelessWidget {
  const ProfileWalletCard({
    super.key,
    required this.name,
    required this.avatarId,
    required this.onTap,
    this.wallet,
  });

  final String name;
  final String avatarId;
  final VoidCallback onTap;

  /// Source du solde. Null : le bloc affiche seulement le profil.
  final WalletSource? wallet;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      semanticLabel: name,
      onTap: onTap,
      pressedScale: 0.96,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
        decoration: BoxDecoration(
          color: ComicPalette.paper,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: ComicPalette.ink, width: 3),
          boxShadow: const [
            BoxShadow(color: ComicPalette.ink, offset: Offset(4, 4)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AvatarView(avatarId: avatarId, size: 46, semanticLabel: name),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      name.toUpperCase(),
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontFamily: 'Bangers',
                        fontSize: 24,
                        height: 1,
                        letterSpacing: 1.2,
                        color: ComicPalette.ink,
                      ),
                    ),
                  ),
                  if (wallet != null) ...[
                    const SizedBox(height: 4),
                    _BalancePill(wallet: wallet!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pastille jaune « 120 pièces ». « … » tant que le solde n'est pas lu, rien en cas d'erreur.
/// Le texte n'est jamais tronqué : il se réduit (FittedBox) si la place manque.
class _BalancePill extends StatelessWidget {
  const _BalancePill({required this.wallet});

  final WalletSource wallet;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<WalletState>(
      stream: wallet.watch(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const SizedBox.shrink();
        final state = snapshot.data;
        final label =
            state == null ? '…' : '${state.balance} ${Strings.walletCoins}';
        return Container(
          key: const ValueKey('profile-wallet-balance'),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: ComicPalette.yellow,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ComicPalette.ink, width: 2),
          ),
          child: Semantics(
            label: label,
            excludeSemantics: true,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.monetization_on,
                  size: 16,
                  color: ComicPalette.ink,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13,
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
