import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/device_token_service.dart';
import 'package:kahwetne/core/multiplayer/device_tokens.dart';
import 'package:kahwetne/core/multiplayer/push_gateway.dart';

class _FakeGateway implements PushGateway {
  PushPermission current = PushPermission.notDetermined;
  PushPermission afterRequest = PushPermission.granted;
  String? tokenValue = 't1';
  int requests = 0;
  final refreshes = StreamController<String>.broadcast();

  @override
  Future<PushPermission> permission() async => current;

  @override
  Future<PushPermission> requestPermission() async {
    requests += 1;
    current = afterRequest;
    return current;
  }

  @override
  Future<String?> token() async => tokenValue;

  @override
  Stream<String> get tokenRefreshes => refreshes.stream;
}

class _FakeStore implements DeviceTokenStore {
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
  late _FakeGateway gateway;
  late _FakeStore store;
  late DeviceTokenService service;

  setUp(() {
    gateway = _FakeGateway();
    store = _FakeStore();
    service = DeviceTokenService(
      gateway: gateway,
      registry: DeviceTokenRegistry(store: store),
    );
  });

  tearDown(() async {
    await gateway.refreshes.close();
  });

  group('DeviceTokenService (#1985)', () {
    test('sans action du joueur : ni permission, ni jeton', () async {
      await service.ensureRegistered(
        uid: 'u1',
        locale: 'fr',
        userActed: false,
      );
      expect(gateway.requests, 0);
      expect(store.log, isEmpty);
    });

    test('après action, permission inconnue : demandée puis écrite', () async {
      await service.ensureRegistered(
        uid: 'u1',
        locale: 'fr',
        userActed: true,
      );
      expect(gateway.requests, 1);
      expect(store.log, ['save u1 t1 fr']);
    });

    test('permission refusée : ni nouvelle demande, ni écriture', () async {
      gateway.current = PushPermission.denied;
      await service.ensureRegistered(
        uid: 'u1',
        locale: 'fr',
        userActed: true,
      );
      expect(gateway.requests, 0);
      expect(store.log, isEmpty);
    });

    test('permission accordée : pas de nouvelle demande', () async {
      gateway.current = PushPermission.granted;
      await service.ensureRegistered(
        uid: 'u1',
        locale: 'ar',
        userActed: true,
      );
      expect(gateway.requests, 0);
      expect(store.log, ['save u1 t1 ar']);
    });

    test('demande refusée à l\'instant : rien n\'est écrit', () async {
      gateway.afterRequest = PushPermission.denied;
      await service.ensureRegistered(
        uid: 'u1',
        locale: 'fr',
        userActed: true,
      );
      expect(gateway.requests, 1);
      expect(store.log, isEmpty);
    });

    test('pas de jeton FCM : rien n\'est écrit', () async {
      gateway.current = PushPermission.granted;
      gateway.tokenValue = null;
      await service.ensureRegistered(
        uid: 'u1',
        locale: 'fr',
        userActed: true,
      );
      expect(store.log, isEmpty);
    });

    test('renouvellement du jeton : le nouveau est enregistré', () async {
      gateway.current = PushPermission.granted;
      await service.ensureRegistered(
        uid: 'u1',
        locale: 'fr',
        userActed: true,
      );
      gateway.refreshes.add('t2');
      await Future<void>.delayed(Duration.zero);
      expect(store.log, ['save u1 t1 fr', 'remove u1 t1', 'save u1 t2 fr']);
    });

    test('déconnexion : jeton retiré et renouvellements ignorés ensuite',
        () async {
      gateway.current = PushPermission.granted;
      await service.ensureRegistered(
        uid: 'u1',
        locale: 'fr',
        userActed: true,
      );
      await service.signOut();
      gateway.refreshes.add('t3');
      await Future<void>.delayed(Duration.zero);
      expect(store.log, ['save u1 t1 fr', 'remove u1 t1']);
    });
    test('au lancement : jeton enregistré si la permission est accordée (#2193)',
        () async {
      gateway.current = PushPermission.granted;
      await service.registerIfGranted(uid: 'u1', locale: 'fr');
      expect(store.log, ['save u1 t1 fr']);
      expect(gateway.requests, 0);
    });

    test('au lancement : rien et aucune demande si la permission n\'est pas accordée',
        () async {
      gateway.current = PushPermission.notDetermined;
      await service.registerIfGranted(uid: 'u1', locale: 'fr');
      expect(store.log, isEmpty);
      expect(gateway.requests, 0);
    });

    test('au lancement : refus définitif, rien ni demande', () async {
      gateway.current = PushPermission.denied;
      await service.registerIfGranted(uid: 'u1', locale: 'fr');
      expect(store.log, isEmpty);
      expect(gateway.requests, 0);
    });

    test('au lancement : renouvellement du jeton suivi ensuite', () async {
      gateway.current = PushPermission.granted;
      await service.registerIfGranted(uid: 'u1', locale: 'fr');
      gateway.refreshes.add('t2');
      await Future<void>.delayed(Duration.zero);
      expect(store.log, ['save u1 t1 fr', 'remove u1 t1', 'save u1 t2 fr']);
    });

  });
}
