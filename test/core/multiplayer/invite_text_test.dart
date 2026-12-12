// Texte d'invitation et extraction du code collé (#1637).
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/invite_text.dart';

void main() {
  group('buildInviteText', () {
    test('contient le code en français', () {
      expect(buildInviteText('ABC23'), contains('Code : ABC23'));
    });

    test('contient le code en arabe', () {
      final text = buildInviteText('ABC23', arabic: true);
      expect(text, contains('الرمز: ABC23'));
    });
  });

  group('extractRoomCode', () {
    test('retrouve le code dans le message collé', () {
      expect(extractRoomCode(buildInviteText('ABC23')), 'ABC23');
    });

    test('retrouve le code dans le message arabe', () {
      expect(extractRoomCode(buildInviteText('ABC23', arabic: true)), 'ABC23');
    });

    test('accepte un code tapé seul, en minuscules', () {
      expect(extractRoomCode(' abc23 '), 'ABC23');
    });

    test('refuse un texte sans code valide', () {
      expect(extractRoomCode('bonjour tout le monde'), isNull);
    });

    test('refuse un code avec un caractère exclu (O, 0, I, 1)', () {
      expect(extractRoomCode('Code : AB0CD'), isNull);
    });
  });
}
