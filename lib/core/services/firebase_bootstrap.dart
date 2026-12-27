import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Initialisation de Firebase pour le mode en ligne (issue #1340).
///
/// Le jeu hors ligne ne doit jamais dépendre de Firebase : si la configuration
/// (google-services.json, GoogleService-Info.plist) manque, l'application démarre
/// quand même et le mode en ligne reste indisponible.

/// Fonction d'initialisation, injectable pour les tests (le vrai SDK ne tourne pas en test).
typedef FirebaseInitializer = Future<void> Function();

/// App Check (issue #1511) : atteste que les requêtes viennent de l'application.
/// Fournisseur de débogage en mode debug, Play Integrity et DeviceCheck sinon.
/// Le blocage des requêtes non attestées se règle dans la console Firebase.
Future<void> activateAppCheck() => FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleDeviceCheckProvider(),
    );

/// Initialise Firebase puis App Check. Renvoie `true` si Firebase est prêt,
/// `false` sinon (jamais d'exception). Un échec d'App Check ne coupe pas le mode en ligne.
Future<bool> initFirebaseIfConfigured({
  FirebaseInitializer? initializer,
  FirebaseInitializer appCheck = activateAppCheck,
}) async {
  try {
    await (initializer ??
        () => Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform,
            ))();
  } catch (error, stack) {
    // Journal seulement : le jeu hors ligne continue de fonctionner.
    debugPrint('Firebase non initialisé (mode en ligne désactivé) : $error');
    if (kDebugMode) debugPrintStack(stackTrace: stack);
    return false;
  }
  try {
    await appCheck();
  } catch (error) {
    debugPrint('App Check non activé : $error');
  }
  return true;
}
