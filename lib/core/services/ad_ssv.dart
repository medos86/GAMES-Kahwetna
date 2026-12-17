import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Options SSV : l'identifiant du joueur et le type de récompense partent avec la pub.
///
/// Sans identifiant (pas encore connecté), on ne pose aucune option : le callback
/// serait sans destinataire, donc la récompense n'est pas créditée.
ServerSideVerificationOptions? ssvOptionsFor(
  String? uid, {
  String? customData,
}) {
  if (uid == null || uid.isEmpty) return null;
  return ServerSideVerificationOptions(userId: uid, customData: customData);
}
