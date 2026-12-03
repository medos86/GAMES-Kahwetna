import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/room_code.dart';

void main() {
  group('Code de salle : validation (#1343)', () {
    test('de 4 à 6 caractères de l\'alphabet : valide', () {
      expect(isValidRoomCode('ABCD'), isTrue);
      expect(isValidRoomCode('ABCDEF'), isTrue);
    });

    test('trop court ou trop long : refusé', () {
      expect(isValidRoomCode('ABC'), isFalse);
      expect(isValidRoomCode('ABCDEFG'), isFalse);
    });

    test('caractères ambigus (0, O, 1, I) : refusés', () {
      expect(isValidRoomCode('AB0D'), isFalse);
      expect(isValidRoomCode('ABOD'), isFalse);
      expect(isValidRoomCode('AB1D'), isFalse);
      expect(isValidRoomCode('ABID'), isFalse);
    });

    test('minuscules et espaces acceptés après normalisation', () {
      expect(isValidRoomCode(' ab2c '), isTrue);
      expect(normalizeRoomCode(' ab2c '), 'AB2C');
    });
  });

  group('Code de salle : tirage (#1343)', () {
    test('longueur par défaut, uniquement des caractères autorisés', () {
      final code = generateRoomCode(random: Random(1));
      expect(code.length, kRoomCodeDefaultLength);
      expect(isValidRoomCode(code), isTrue);
    });

    test('longueurs minimale et maximale respectées', () {
      expect(generateRoomCode(random: Random(2), length: 4).length, 4);
      expect(generateRoomCode(random: Random(3), length: 6).length, 6);
    });

    test('plusieurs tirages donnent des codes différents', () {
      final random = Random(4);
      final codes = {
        for (var i = 0; i < 50; i++) generateRoomCode(random: random),
      };
      expect(codes.length, greaterThan(40));
    });
  });
}
