import 'package:cloud_firestore/cloud_firestore.dart';

import '../i18n/app_language.dart';
import 'device_token_service.dart';
import 'device_tokens.dart';
import 'push_gateway.dart';

/// Service réel (FCM + Firestore) utilisé par l'app.
DeviceTokenService pushServiceFor(FirebaseFirestore firestore) {
  return DeviceTokenService(
    gateway: FirebaseMessagingGateway(),
    registry: DeviceTokenRegistry(
      store: FirestoreDeviceTokenStore(db: firestore),
    ),
  );
}

/// Lancement de l'app (#2193) : enregistre le jeton FCM si la permission est déjà accordée.
/// Ne demande jamais la permission. Les erreurs sont ignorées : la notification est un bonus.
Future<void> registerPushAtLaunch({
  required Future<String?> Function() signIn,
  FirebaseFirestore? firestore,
}) async {
  try {
    final uid = await signIn();
    if (uid == null) return;
    await pushServiceFor(firestore ?? FirebaseFirestore.instance)
        .registerIfGranted(uid: uid, locale: appLanguage.value.name);
  } catch (_) {
    // Ignoré : une erreur ici ne doit jamais bloquer le lancement.
  }
}

/// Passage en mode « En ligne » (#2196) : action volontaire du joueur. Demande la permission
/// de notification si elle n'est pas encore décidée, puis enregistre le jeton. Ne lève jamais.
Future<void> registerPushOnOnlineAction({
  required DeviceTokenService service,
  required String uid,
  required String locale,
}) async {
  try {
    await service.ensureRegistered(uid: uid, locale: locale, userActed: true);
  } catch (_) {
    // Ignoré : la notification est un bonus, le jeu en ligne continue.
  }
}
