import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../../core/wallet/wallet_source.dart';
import '../../core/wallet/wallet_state.dart';
import 'earn_coins_screen.dart';

/// Pastille du solde de pièces (issue #1893), à afficher dans la barre du haut.
/// Se met à jour dès que le solde change. Un appui ouvre « Gagner des pièces » (#1894).
/// Rien à afficher tant que le solde n'est pas lu.
/// Largeur réservée à droite du bandeau d'invitation (#1909), pour que la pastille
/// ne soit jamais recouverte. Un test mesure la pastille et vérifie qu'elle tient ici.
const double kWalletBadgeReserve = 150;

class WalletBadge extends StatefulWidget {
  const WalletBadge({super.key, required this.source});

  final WalletSource source;

  @override
  State<WalletBadge> createState() => _WalletBadgeState();
}

class _WalletBadgeState extends State<WalletBadge> {
  late final Stream<WalletState> _stream = widget.source.watch();

  void _openEarnScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EarnCoinsScreen(wallet: widget.source),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<WalletState>(
      stream: _stream,
      builder: (context, snapshot) {
        final wallet = snapshot.data;
        if (snapshot.hasError || wallet == null) {
          return const SizedBox.shrink();
        }
        final label = '${wallet.balance} ${Strings.walletCoins}';
        return GestureDetector(
          onTap: () => _openEarnScreen(context),
          child: Container(
            key: const ValueKey('wallet-badge'),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.amber.shade200,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.brown, width: 2),
            ),
            child: Semantics(
              label: label,
              excludeSemantics: true,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.monetization_on,
                    size: 18,
                    color: Colors.brown,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: Colors.brown,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
