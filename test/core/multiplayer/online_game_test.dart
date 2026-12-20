// Registre des jeux en ligne et paramétrage de la salle (#2043).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/invite_text.dart';
import 'package:kahwetne/core/multiplayer/online_game.dart';
import 'package:kahwetne/core/multiplayer/room_service.dart';

void main() {
  group('registre', () {
    test('Chkobba est en ligne, à 2 joueurs', () {
      expect(onlineGameById('chkobba'), chkobbaGame);
      expect(chkobbaGame.playerCount, 2);
    });

    test('Domino est en ligne, à 2 joueurs (#2079)', () {
      expect(onlineGameById('domino'), dominoGame);
      expect(dominoGame.playerCount, 2);
    });

    test('un jeu inconnu renvoie null', () {
      expect(onlineGameById('inconnu'), isNull);
    });

    test('kRoomPlayerCount vient du jeu Chkobba', () {
      expect(kRoomPlayerCount, chkobbaGame.playerCount);
    });
  });

  group('decideJoin avec taille de salle', () {
    test('une salle à 4 joueurs accepte un 3e joueur', () {
      expect(
        decideJoin(['a', 'b'], 'c', playerCount: 4),
        JoinOutcome.joined,
      );
    });

    test('une salle à 4 joueurs refuse le 5e', () {
      expect(
        decideJoin(['a', 'b', 'c', 'd'], 'e', playerCount: 4),
        JoinOutcome.full,
      );
    });

    test('sans paramètre, la taille par défaut reste 2', () {
      expect(decideJoin(['a', 'b'], 'c'), JoinOutcome.full);
    });
  });

  group('buildInviteText avec jeu', () {
    test('utilise le libellé français du jeu', () {
      const game = OnlineGame(
        id: 'domino',
        name: 'Domino',
        frenchLabel: 'le Domino',
        arabicLabel: 'الدومينو',
        playerCount: 4,
      );
      expect(
        buildInviteText('ABC23', game: game),
        contains('Viens jouer le Domino avec moi'),
      );
    });

    test('le texte par défaut reste celui de la Chkobba', () {
      expect(
        buildInviteText('ABC23'),
        contains('Viens jouer la Chkobba avec moi'),
      );
    });

    test('le libellé arabe du jeu est utilisé', () {
      expect(
        buildInviteText('ABC23', arabic: true),
        contains('تعال العب الشكوبة معايا'),
      );
    });
  });
}
