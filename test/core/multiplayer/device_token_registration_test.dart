import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/device_token_registration.dart';
import 'package:kahwetne/core/multiplayer/device_token_service.dart';
import 'package:kahwetne/core/multiplayer/device_tokens.dart';
import 'package:kahwetne/core/multiplayer/push_gateway.dart';

class _Gateway implements PushGateway {
  PushPermission current = PushPermission.notDetermined;
  PushPermission afterRequest = PushPermission.granted;
  int requests = 0;
  final _refreshes = StreamController<String>.broadcast();

  @override
  Future<PushPermission> permission() async => current;

  @override
  Future<PushPermission> requestPermission() async {
    requests += 1;
    current = afterRequest;
    return current;
  }

  @override
  Future<String?> token() async => 't1';

  @override
  Stream<String> get tokenRefreshes => _refreshes.stream;
}

class _Store implements DeviceTokenStore {
  final List<String> log = [];

  @override
  Future<void> save(String uid, String token, String locale) async {
    log.add('save $uid $token $locale');
  }

  @override
  Future<void> remove(String uid, String token) async {
    log.add('remove $uid $token');
  }
}

void main() {
  test('En ligne : demande la permission puis enregistre', () async {
    final gateway = _Gateway();
    final store = _Store();
    final service = DeviceTokenService(
      gateway: gateway,
      registry: DeviceTokenRegistry(store: store),
    );
    await registerPushOnOnlineAction(
      service: service,
      uid: 'u1',
      locale: 'fr',
    );
    expect(gateway.requests, 1);
    expect(store.log, ['save u1 t1 fr']);
  });

  test('En ligne : permission refusée, rien enregistré', () async {
    final gateway = _Gateway()..afterRequest = PushPermission.denied;
    final store = _Store();
    final service = DeviceTokenService(
      gateway: gateway,
      registry: DeviceTokenRegistry(store: store),
    );
    await registerPushOnOnlineAction(
      service: service,
      uid: 'u1',
      locale: 'fr',
    );
    expect(gateway.requests, 1);
    expect(store.log, isEmpty);
  });
}
