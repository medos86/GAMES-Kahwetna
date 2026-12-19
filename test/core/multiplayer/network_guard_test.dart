import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/network_guard.dart';

void main() {
  group('délai des appels réseau (#1982)', () {
    test('réponse dans le délai : la valeur est renvoyée', () async {
      final value = await withNetworkTimeout(
        Future.value(42),
        timeout: const Duration(seconds: 1),
      );
      expect(value, 42);
    });

    test('pas de réponse dans le délai : connexion perdue', () async {
      final slow = Future<int>.delayed(
        const Duration(milliseconds: 200),
        () => 1,
      );
      await expectLater(
        withNetworkTimeout(slow, timeout: const Duration(milliseconds: 10)),
        throwsA(isA<ConnectionLostException>()),
      );
    });

    test('erreur réelle : remontée telle quelle, pas transformée', () async {
      await expectLater(
        withNetworkTimeout(
          Future<int>.error(StateError('serveur')),
          timeout: const Duration(seconds: 1),
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}
