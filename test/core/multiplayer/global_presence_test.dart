import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/global_presence_boot.dart';
import 'package:kahwetne/core/multiplayer/presence_rtdb.dart';

/// Base simulée : enregistre l'ordre des écritures et permet de simuler la connexion.
class _FakeStore implements PresenceStore {
  final _connected = StreamController<bool>.broadcast();
  final List<String> ops = [];

  @override
  Stream<bool> get connected => _connected.stream;

  void setConnected(bool value) => _connected.add(value);

  @override
  Future<void> onDisconnectSet(String path, String value) async {
    ops.add('onDisconnect $path=$value');
  }

  @override
  Future<void> set(String path, String value) async {
    ops.add('set $path=$value');
  }
}

void main() {
  group('présence globale (#1974)', () {
    test('le chemin est status/{uid}', () {
      expect(globalPresencePath('abc'), 'status/abc');
    });

    test('onDisconnect est enregistré avant d\'écrire online', () async {
      final store = _FakeStore();
      final presence = GlobalPresence(store: store, uid: 'abc');
      await presence.start();
      store.setConnected(true);
      await Future<void>.delayed(Duration.zero);
      expect(store.ops, [
        'onDisconnect status/abc=offline',
        'set status/abc=online',
      ]);
    });

    test(
      'pas d\'écriture tant que la connexion n\'est pas établie',
      () async {
        final store = _FakeStore();
        final presence = GlobalPresence(store: store, uid: 'abc');
        await presence.start();
        store.setConnected(false);
        await Future<void>.delayed(Duration.zero);
        expect(store.ops, isEmpty);
      },
    );

    test('reconnexion : la présence est republiée', () async {
      final store = _FakeStore();
      final presence = GlobalPresence(store: store, uid: 'abc');
      await presence.start();
      store.setConnected(true);
      store.setConnected(false);
      store.setConnected(true);
      await Future<void>.delayed(Duration.zero);
      expect(store.ops.where((o) => o.endsWith('=online')), hasLength(2));
    });

    test('detach cesse de publier sans rien écrire', () async {
      final store = _FakeStore();
      final presence = GlobalPresence(store: store, uid: 'abc');
      await presence.start();
      await presence.detach();
      store.setConnected(true);
      await Future<void>.delayed(Duration.zero);
      expect(store.ops, isEmpty);
    });

    test('stop passe hors ligne et ne réagit plus', () async {
      final store = _FakeStore();
      final presence = GlobalPresence(store: store, uid: 'abc');
      await presence.start();
      await presence.stop();
      store.setConnected(true);
      await Future<void>.delayed(Duration.zero);
      expect(store.ops, ['set status/abc=offline']);
    });

    test('démarrage : connexion anonyme puis présence', () async {
      final store = _FakeStore();
      final presence = await startGlobalPresence(
        signIn: () async => 'uid1',
        store: store,
      );
      store.setConnected(true);
      await Future<void>.delayed(Duration.zero);
      expect(presence, isNotNull);
      expect(store.ops.last, 'set status/uid1=online');
    });

    test('pas d\'uid : rien n\'est démarré, pas d\'exception', () async {
      final store = _FakeStore();
      final presence = await startGlobalPresence(
        signIn: () async => null,
        store: store,
      );
      expect(presence, isNull);
    });

    test('erreur de connexion : null, jamais d\'exception', () async {
      final store = _FakeStore();
      final presence = await startGlobalPresence(
        signIn: () async => throw StateError('réseau'),
        store: store,
      );
      expect(presence, isNull);
    });
  });

  group('règles RTDB status (#1974)', () {
    test(
      'lecture pour tout connecté, écriture seulement sur son uid',
      () {
        final raw = File('database.rules.json').readAsStringSync();
        final rules = jsonDecode(raw) as Map<String, dynamic>;
        final root = rules['rules'] as Map<String, dynamic>;
        final status = root['status'] as Map<String, dynamic>;
        final uid = status[r'$uid'] as Map<String, dynamic>;
        expect(uid['.read'], 'auth != null');
        expect(uid['.write'], r'auth != null && auth.uid === $uid');
        expect(uid['.validate'], contains("'online'"));
        expect(uid['.validate'], contains("'offline'"));
      },
    );
  });
}
