import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/online_auth.dart';

void main() {
  group('Connexion anonyme (#1341)', () {
    test('succès : renvoie l\'identifiant', () async {
      final auth = OnlineAuth(signIn: () async => 'uid-1');
      expect(await auth.ensureSignedIn(), 'uid-1');
      expect(auth.uid, 'uid-1');
    });

    test('ne connecte qu\'une fois', () async {
      var calls = 0;
      final auth = OnlineAuth(signIn: () async {
        calls++;
        return 'uid-1';
      });
      await auth.ensureSignedIn();
      await auth.ensureSignedIn();
      expect(calls, 1);
    });

    test('échec : renvoie null sans lever d\'exception', () async {
      final auth = OnlineAuth(
        signIn: () async => throw Exception('réseau coupé'),
      );
      expect(await auth.ensureSignedIn(), isNull);
      expect(auth.uid, isNull);
    });

    test('après un échec, une nouvelle tentative peut réussir', () async {
      var attempts = 0;
      final auth = OnlineAuth(signIn: () async {
        attempts++;
        if (attempts == 1) throw Exception('réseau coupé');
        return 'uid-2';
      });
      expect(await auth.ensureSignedIn(), isNull);
      expect(await auth.ensureSignedIn(), 'uid-2');
    });
  });
}
