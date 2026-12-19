import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/push_gateway.dart';

void main() {
  group('pushPermissionFromStatus (#1985)', () {
    test('autorisé et provisoire : accordé', () {
      expect(
        pushPermissionFromStatus(AuthorizationStatus.authorized),
        PushPermission.granted,
      );
      expect(
        pushPermissionFromStatus(AuthorizationStatus.provisional),
        PushPermission.granted,
      );
    });

    test('refusé, y compris définitivement : refusé', () {
      expect(
        pushPermissionFromStatus(AuthorizationStatus.denied),
        PushPermission.denied,
      );
      expect(
        pushPermissionFromStatus(AuthorizationStatus.deniedPermanently),
        PushPermission.denied,
      );
    });

    test('jamais demandé : non décidé', () {
      expect(
        pushPermissionFromStatus(AuthorizationStatus.notDetermined),
        PushPermission.notDetermined,
      );
    });
  });
}
