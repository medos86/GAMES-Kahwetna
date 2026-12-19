import 'package:flutter/material.dart';

import '../../core/services/rewarded_video_service.dart';
import '../../core/strings.dart';

/// Lance directement la pub récompensée « Gagner des pièces », sans écran intermédiaire.
///
/// - Limite du jour atteinte : message, aucune pub.
/// - Pub prête : elle se lance tout de suite.
/// - Pas de pub prête : message « revenir plus tard ».
///
/// Les pièces ne sont jamais ajoutées ici : le callback serveur (SSV) crédite le
/// portefeuille, et le flux du solde met l'affichage à jour tout seul.
Future<void> watchAdForCoins(
  BuildContext context, {
  required bool limitReached,
  Future<bool> Function()? watchAd,
}) async {
  if (limitReached) {
    _showMessage(context, Strings.walletLimitReached);
    return;
  }
  final watch = watchAd ??
      () => RewardedVideoService.instance.watch(
            purpose: RewardedVideoPurpose.walletCoins,
          );
  final earned = await watch();
  if (!context.mounted || earned) return;
  _showMessage(context, Strings.walletNoAd);
}

void _showMessage(BuildContext context, String text) {
  // maybeOf évite le crash sans ScaffoldMessenger (#1948).
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger?.showSnackBar(SnackBar(content: Text(text)));
}
