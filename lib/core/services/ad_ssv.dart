import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Options de vérification côté serveur (issue #1907) : l'identifiant du joueur part
/// avec la pub, et le callback `adRewardCallback` crédite ce joueur (user_id).
///
/// Sans identifiant (pas encore connecté), on ne pose aucune option : le callback
/// serait sans destinataire, donc la récompense n'est pas créditée.
ServerSideVerificationOptions? ssvOptionsFor(String? uid) {
  if (uid == null || uid.isEmpty) return null;
  return ServerSideVerificationOptions(userId: uid);
}
