import 'presence_rtdb.dart';

/// Démarre la présence globale au lancement (#1974). Ne lève jamais d'exception :
/// hors connexion ou sans Firebase, le jeu hors ligne continue. Renvoie null si
/// la présence n'a pas pu démarrer.
Future<GlobalPresence?> startGlobalPresence({
  required Future<String?> Function() signIn,
  required PresenceStore store,
}) async {
  try {
    final uid = await signIn();
    if (uid == null) return null;
    final presence = GlobalPresence(store: store, uid: uid);
    await presence.start();
    return presence;
  } catch (_) {
    return null;
  }
}
