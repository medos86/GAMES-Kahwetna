import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/firebase_bootstrap.dart';

void main() {
  group('Firebase : initialisation tolérante (#1340)', () {
    test('initialisation réussie : renvoie vrai', () async {
      var called = 0;
      final ok = await initFirebaseIfConfigured(
        initializer: () async => called++,
      );
      expect(ok, isTrue);
      expect(called, 1);
    });

    test('config absente : renvoie faux, sans erreur', () async {
      final ok = await initFirebaseIfConfigured(
        initializer: () async => throw StateError('config manquante'),
      );
      expect(ok, isFalse);
    });

    test('erreur non Dart (plateforme) : renvoie faux', () async {
      final ok = await initFirebaseIfConfigured(
        initializer: () async => throw Exception('platform channel'),
      );
      expect(ok, isFalse);
    });
  });
}
