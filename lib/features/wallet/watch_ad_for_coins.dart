import 'package:flutter/material.dart';

import '../../core/services/rewarded_video_service.dart';
import '../../core/strings.dart';
import 'ad_notice_toast.dart';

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
    _showMessage(context, Strings.walletLimitReached, isError: false);
    return;
  }
  final watch = watchAd ??
      () => RewardedVideoService.instance.watch(
            purpose: RewardedVideoPurpose.walletCoins,
          );
  final earned = await watch();
  if (!context.mounted || earned) return;
  _showMessage(context, Strings.walletNoAd, isError: true);
}

void _showMessage(
  BuildContext context,
  String text, {
  required bool isError,
}) {
  // Overlay.maybeOf évite le crash si l'écran n'a pas d'Overlay (#1948).
  showAdNotice(context, text, isError: isError);
}
