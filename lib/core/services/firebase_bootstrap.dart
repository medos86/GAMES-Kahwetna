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

/// Initialise Firebase. Renvoie `true` si c'est réussi, `false` sinon (jamais d'exception).
Future<bool> initFirebaseIfConfigured({
  FirebaseInitializer? initializer,
}) async {
  try {
    await (initializer ??
        () => Firebase.initializeApp(
              options: DefaultFirebaseOptions.currentPlatform,
            ))();
    return true;
  } catch (error, stack) {
    // Journal seulement : le jeu hors ligne continue de fonctionner.
    debugPrint('Firebase non initialisé (mode en ligne désactivé) : $error');
    if (kDebugMode) debugPrintStack(stackTrace: stack);
    return false;
  }
}
