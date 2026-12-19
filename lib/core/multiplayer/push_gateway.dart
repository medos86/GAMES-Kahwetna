import 'package:firebase_messaging/firebase_messaging.dart';

/// État de la permission de notifications, simplifié pour la logique (#1985).
enum PushPermission { granted, denied, notDetermined }

/// Accès à FCM, isolé pour que la logique reste testable sans plugin.
abstract interface class PushGateway {
  Future<PushPermission> permission();
  Future<PushPermission> requestPermission();
  Future<String?> token();
  Stream<String> get tokenRefreshes;
}

PushPermission pushPermissionFromStatus(AuthorizationStatus status) {
  switch (status) {
    case AuthorizationStatus.authorized:
    case AuthorizationStatus.provisional:
      return PushPermission.granted;
    case AuthorizationStatus.denied:
    case AuthorizationStatus.deniedPermanently:
      return PushPermission.denied;
    case AuthorizationStatus.notDetermined:
      return PushPermission.notDetermined;
  }
}

/// Implémentation réelle via firebase_messaging.
class FirebaseMessagingGateway implements PushGateway {
  FirebaseMessagingGateway({FirebaseMessaging? messaging})
      : _messaging = messaging ?? FirebaseMessaging.instance;

  final FirebaseMessaging _messaging;

  @override
  Future<PushPermission> permission() async {
    final settings = await _messaging.getNotificationSettings();
    return pushPermissionFromStatus(settings.authorizationStatus);
  }

  @override
  Future<PushPermission> requestPermission() async {
    final settings = await _messaging.requestPermission();
    return pushPermissionFromStatus(settings.authorizationStatus);
  }

  @override
  Future<String?> token() => _messaging.getToken();

  @override
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;
}
