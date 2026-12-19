import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/presence_rtdb.dart';

void main() {
  group('chemin de présence (#1688)', () {
    test('un joueur a son chemin dans sa salle', () {
      expect(presencePath('ABC123', 'uid1'), 'presence/ABC123/uid1');
    });

    test('deux joueurs de la même salle ont des chemins distincts', () {
      expect(
        presencePath('ABC123', 'a') == presencePath('ABC123', 'b'),
        isFalse,
      );
    });

    test('les valeurs sont online et offline', () {
      expect(presenceOnline, 'online');
      expect(presenceOffline, 'offline');
    });

    test('une sortie volontaire écrit left, distinct d\'une coupure (#2034)', () {
      expect(presenceLeft, 'left');
      expect(presenceLeft == presenceOffline, isFalse);
    });
  });
}
