import 'package:cloud_firestore/cloud_firestore.dart';

import 'network_guard.dart';

/// Écriture des jetons FCM d'un appareil : users/{uid}/devices/{jeton} (issue #1985).
abstract interface class DeviceTokenStore {
  Future<void> save(String uid, String token, String locale);
  Future<void> remove(String uid, String token);
}

class FirestoreDeviceTokenStore implements DeviceTokenStore {
  FirestoreDeviceTokenStore({required this.db});

  final FirebaseFirestore db;

  DocumentReference<Map<String, dynamic>> _doc(String uid, String token) =>
      db.collection('users').doc(uid).collection('devices').doc(token);

  @override
  Future<void> save(String uid, String token, String locale) {
    return withNetworkTimeout(
      _doc(uid, token).set({
        'locale': locale,
        'updatedAt': FieldValue.serverTimestamp(),
      }),
    );
  }

  @override
  Future<void> remove(String uid, String token) {
    return withNetworkTimeout(_doc(uid, token).delete());
  }
}

/// Garde le dernier jeton enregistré. N'écrit qu'en cas de changement, et retire
/// l'ancien jeton quand FCM en fournit un nouveau pour le même joueur.
class DeviceTokenRegistry {
  DeviceTokenRegistry({required this.store});

  final DeviceTokenStore store;
  String? _uid;
  String? _token;
  String? _locale;

  Future<void> register({
    required String uid,
    required String token,
    required String locale,
  }) async {
    if (uid == _uid && token == _token && locale == _locale) return;
    if (uid == _uid && _token != null && _token != token) {
      await store.remove(uid, _token!);
    }
    await store.save(uid, token, locale);
    _uid = uid;
    _token = token;
    _locale = locale;
  }

  /// À appeler à la déconnexion : le jeton ne reçoit plus les invitations.
  Future<void> unregister() async {
    final uid = _uid;
    final token = _token;
    _uid = null;
    _token = null;
    _locale = null;
    if (uid != null && token != null) await store.remove(uid, token);
  }
}

/// Demande de permission seulement après une action du joueur, jamais au lancement (#1985).
bool shouldAskNotificationPermission({
  required bool userActed,
  required bool alreadyGranted,
  required bool deniedForever,
}) =>
    userActed && !alreadyGranted && !deniedForever;
