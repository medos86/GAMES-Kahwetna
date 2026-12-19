import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/challenge_state.dart';

void main() {
  // Table attendue, écrite à la main (issue #1984).
  // Toute paire absente de cette table doit lever IllegalChallengeTransition.
  const expected = <ChallengeState, Map<ChallengeEvent, ChallengeState>>{
    ChallengeState.idle: {ChallengeEvent.startSend: ChallengeState.sending},
    ChallengeState.sending: {
      ChallengeEvent.sendConfirmed: ChallengeState.waiting,
      ChallengeEvent.sendRefused: ChallengeState.failed,
      ChallengeEvent.sendUnconfirmed: ChallengeState.failed,
    },
    ChallengeState.waiting: {
      ChallengeEvent.friendAccepted: ChallengeState.accepted,
      ChallengeEvent.friendDeclined: ChallengeState.declined,
      ChallengeEvent.userCancelled: ChallengeState.cancelled,
      ChallengeEvent.timedOut: ChallengeState.expired,
    },
  };

  group('nextChallengeState', () {
    for (final state in ChallengeState.values) {
      for (final event in ChallengeEvent.values) {
        test('${state.name} + ${event.name}', () {
          final allowed = expected[state]?[event];
          if (allowed != null) {
            expect(nextChallengeState(state, event), allowed);
          } else if (event == ChallengeEvent.reset &&
              isChallengeTerminal(state)) {
            expect(nextChallengeState(state, event), ChallengeState.idle);
          } else {
            expect(
              () => nextChallengeState(state, event),
              throwsA(isA<IllegalChallengeTransition>()),
            );
          }
        });
      }
    }

    test('le chemin nominal aboutit à accepted', () {
      var s = ChallengeState.idle;
      for (final e in [
        ChallengeEvent.startSend,
        ChallengeEvent.sendConfirmed,
        ChallengeEvent.friendAccepted,
      ]) {
        s = nextChallengeState(s, e);
      }
      expect(s, ChallengeState.accepted);
    });

    test('un défi refusé peut être remis à zéro puis renvoyé', () {
      var s = ChallengeState.declined;
      s = nextChallengeState(s, ChallengeEvent.reset);
      expect(s, ChallengeState.idle);
      expect(
        nextChallengeState(s, ChallengeEvent.startSend),
        ChallengeState.sending,
      );
    });

    test('IllegalChallengeTransition donne un message lisible', () {
      const e = IllegalChallengeTransition(
        ChallengeState.idle,
        ChallengeEvent.timedOut,
      );
      expect(e.toString(), 'Transition interdite : idle + timedOut');
    });
  });

  group('libération de la réservation', () {
    test('seuls les états non terminaux ne libèrent pas', () {
      const open = <ChallengeState>{
        ChallengeState.idle,
        ChallengeState.sending,
        ChallengeState.waiting,
      };
      for (final state in ChallengeState.values) {
        expect(challengeReleasesHold(state), !open.contains(state),
            reason: state.name);
        expect(isChallengeTerminal(state), challengeReleasesHold(state));
      }
    });
  });
}
