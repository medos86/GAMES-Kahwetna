import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/connection_watcher.dart';

void main() {
  group('isConnectedValue (#1982)', () {
    test('true signale une connexion active', () {
      expect(isConnectedValue(true), isTrue);
    });

    test('false, null ou autre valeur : hors connexion', () {
      expect(isConnectedValue(false), isFalse);
      expect(isConnectedValue(null), isFalse);
      expect(isConnectedValue('true'), isFalse);
      expect(isConnectedValue(1), isFalse);
    });
  });
}
