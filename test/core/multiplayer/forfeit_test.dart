import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/forfeit.dart';

void main() {
  group('forfeitIfOpponentLeft', () {
    test('adversaire hors-ligne : je gagne par forfait', () {
      final out = forfeitIfOpponentLeft(
        myUid: 'me',
        opponentUid: 'them',
        opponentPresence: PresenceState.offline,
        gameOver: false,
      );
      expect(out, isNotNull);
      expect(out!.winnerUid, 'me');
      expect(out.loserUid, 'them');
    });

    test('adversaire en ligne : pas de forfait', () {
      expect(
        forfeitIfOpponentLeft(
          myUid: 'me',
          opponentUid: 'them',
          opponentPresence: PresenceState.online,
          gameOver: false,
        ),
        isNull,
      );
    });

    test('partie déjà terminée : pas de second forfait', () {
      expect(
        forfeitIfOpponentLeft(
          myUid: 'me',
          opponentUid: 'them',
          opponentPresence: PresenceState.offline,
          gameOver: true,
        ),
        isNull,
      );
    });

    test('même uid des deux côtés : rien', () {
      expect(
        forfeitIfOpponentLeft(
          myUid: 'me',
          opponentUid: 'me',
          opponentPresence: PresenceState.offline,
          gameOver: false,
        ),
        isNull,
      );
    });
  });
}
