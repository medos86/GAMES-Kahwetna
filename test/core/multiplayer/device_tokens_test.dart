import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/device_tokens.dart';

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
  group('DeviceTokenRegistry (#1985)', () {
    test('premier enregistrement : écrit le jeton', () async {
      final store = _FakeStore();
      await DeviceTokenRegistry(store: store)
          .register(uid: 'u1', token: 't1', locale: 'fr');
      expect(store.log, ['save u1 t1 fr']);
    });

    test('même jeton et même langue : aucune écriture en double', () async {
      final store = _FakeStore();
      final registry = DeviceTokenRegistry(store: store);
      await registry.register(uid: 'u1', token: 't1', locale: 'fr');
      await registry.register(uid: 'u1', token: 't1', locale: 'fr');
      expect(store.log, ['save u1 t1 fr']);
    });

    test('langue changée : réécrit le jeton', () async {
      final store = _FakeStore();
      final registry = DeviceTokenRegistry(store: store);
      await registry.register(uid: 'u1', token: 't1', locale: 'fr');
      await registry.register(uid: 'u1', token: 't1', locale: 'ar');
      expect(store.log, ['save u1 t1 fr', 'save u1 t1 ar']);
    });

    test('jeton renouvelé : retire l\'ancien, écrit le nouveau', () async {
      final store = _FakeStore();
      final registry = DeviceTokenRegistry(store: store);
      await registry.register(uid: 'u1', token: 't1', locale: 'fr');
      await registry.register(uid: 'u1', token: 't2', locale: 'fr');
      expect(store.log, ['save u1 t1 fr', 'remove u1 t1', 'save u1 t2 fr']);
    });

    test('changement de compte : pas de retrait de l\'ancien compte', () async {
      final store = _FakeStore();
      final registry = DeviceTokenRegistry(store: store);
      await registry.register(uid: 'u1', token: 't1', locale: 'fr');
      await registry.register(uid: 'u2', token: 't1', locale: 'fr');
      expect(store.log, ['save u1 t1 fr', 'save u2 t1 fr']);
    });

    test('déconnexion : retire le jeton courant une seule fois', () async {
      final store = _FakeStore();
      final registry = DeviceTokenRegistry(store: store);
      await registry.register(uid: 'u1', token: 't1', locale: 'fr');
      await registry.unregister();
      await registry.unregister();
      expect(store.log, ['save u1 t1 fr', 'remove u1 t1']);
    });

    test('déconnexion sans jeton : rien à faire', () async {
      final store = _FakeStore();
      await DeviceTokenRegistry(store: store).unregister();
      expect(store.log, isEmpty);
    });
  });

  group('shouldAskNotificationPermission (#1985)', () {
    test('demandée après une action, sans refus définitif', () {
      expect(
        shouldAskNotificationPermission(
          userActed: true,
          alreadyGranted: false,
          deniedForever: false,
        ),
        isTrue,
      );
    });

    test('jamais au lancement (pas d\'action)', () {
      expect(
        shouldAskNotificationPermission(
          userActed: false,
          alreadyGranted: false,
          deniedForever: false,
        ),
        isFalse,
      );
    });

    test('jamais redemandée si refusée ou déjà accordée', () {
      expect(
        shouldAskNotificationPermission(
          userActed: true,
          alreadyGranted: false,
          deniedForever: true,
        ),
        isFalse,
      );
      expect(
        shouldAskNotificationPermission(
          userActed: true,
          alreadyGranted: true,
          deniedForever: false,
        ),
        isFalse,
      );
    });
  });
}
