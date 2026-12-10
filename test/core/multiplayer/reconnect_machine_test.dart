import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/reconnect_machine.dart';

void main() {
  group('reprise après coupure', () {
    test('connexion stable : aucune tentative, aucun message', () {
      final machine = ReconnectMachine();

      expect(machine.state, LinkState.connected);
      expect(machine.nextAttemptDelay(Duration.zero), isNull);
      expect(machine.userMessage, isNull);
    });

    test('rétablissement en moins de 10 s : retour à l\'état initial', () {
      final machine = ReconnectMachine();
      machine.onLinkLost(Duration.zero);
      machine.onAttemptFailed();
      machine.onRecovered();

      expect(machine.state, LinkState.connected);
      expect(machine.attempts, 0);
      expect(machine.userMessage, isNull);
    });

    test('tentatives espacées : 0, 1, 2, 4 s puis 4 s', () {
      final machine = ReconnectMachine();
      machine.onLinkLost(Duration.zero);

      final delays = <Duration?>[];
      var now = Duration.zero;
      for (var i = 0; i < 4; i++) {
        final delay = machine.nextAttemptDelay(now);
        delays.add(delay);
        machine.onAttemptFailed();
        now += delay ?? Duration.zero;
      }

      expect(delays, [
        Duration.zero,
        const Duration(seconds: 1),
        const Duration(seconds: 2),
        const Duration(seconds: 4),
      ]);
    });

    test('le délai est raccourci pour ne pas dépasser la fenêtre de 10 s', () {
      final machine = ReconnectMachine();
      machine.onLinkLost(Duration.zero);
      for (var i = 0; i < 4; i++) {
        machine.onAttemptFailed();
      }

      final delay = machine.nextAttemptDelay(const Duration(seconds: 7));

      expect(delay, const Duration(seconds: 3));
    });

    test('fenêtre écoulée : échec, message clair, plus de tentative', () {
      final machine = ReconnectMachine();
      machine.onLinkLost(Duration.zero);

      final delay = machine.nextAttemptDelay(const Duration(seconds: 10));

      expect(delay, isNull);
      expect(machine.state, LinkState.failed);
      expect(machine.userMessage, kReconnectFailedMessage);
      expect(machine.nextAttemptDelay(const Duration(seconds: 11)), isNull);
    });

    test('coupure pendant une reprise : la fenêtre ne repart pas', () {
      final machine = ReconnectMachine();
      machine.onLinkLost(Duration.zero);
      machine.onLinkLost(const Duration(seconds: 8));

      expect(machine.nextAttemptDelay(const Duration(seconds: 10)), isNull);
      expect(machine.state, LinkState.failed);
    });

    test('nouvelle coupure après rétablissement : nouvelle fenêtre', () {
      final machine = ReconnectMachine();
      machine.onLinkLost(Duration.zero);
      machine.onRecovered();
      machine.onLinkLost(const Duration(seconds: 60));

      final delay = machine.nextAttemptDelay(const Duration(seconds: 61));

      expect(delay, Duration.zero);
      expect(machine.state, LinkState.reconnecting);
    });

    test('échec d\'une tentative ignoré hors reprise', () {
      final machine = ReconnectMachine();
      machine.onAttemptFailed();

      expect(machine.attempts, 0);
      expect(machine.state, LinkState.connected);
    });

    test('politique personnalisée : fenêtre de 3 s', () {
      final machine = ReconnectMachine(
        policy: const ReconnectPolicy(deadline: Duration(seconds: 3)),
      );
      machine.onLinkLost(Duration.zero);

      expect(
        machine.nextAttemptDelay(const Duration(seconds: 3)),
        isNull,
      );
      expect(machine.state, LinkState.failed);
    });
  });
}
