import 'package:cloud_firestore/cloud_firestore.dart';

import '../i18n/app_language.dart';
import 'device_token_service.dart';
import 'device_tokens.dart';
import 'push_gateway.dart';

/// Lancement de l'app (#2193) : enregistre le jeton FCM si la permission est déjà accordée.
/// Ne demande jamais la permission. Les erreurs sont ignorées : la notification est un bonus.
Future<void> registerPushAtLaunch({
  required Future<String?> Function() signIn,
  FirebaseFirestore? firestore,
}) async {
  try {
    final uid = await signIn();
    if (uid == null) return;
    final service = DeviceTokenService(
      gateway: FirebaseMessagingGateway(),
      registry: DeviceTokenRegistry(
        store: FirestoreDeviceTokenStore(
          db: firestore ?? FirebaseFirestore.instance,
        ),
      ),
    );
    await service.registerIfGranted(uid: uid, locale: appLanguage.value.name);
  } catch (_) {
    // Ignoré : une erreur ici ne doit jamais bloquer le lancement.
  }
}
