import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/multiplayer/friend_code.dart';

void main() {
  group('generateFriendCode', () {
    test('produit un code de la bonne longueur, avec l\'alphabet permis', () {
      final code = generateFriendCode(random: Random(1));
      expect(code.length, kFriendCodeLength);
      expect(isValidFriendCode(code), isTrue);
      for (final char in code.split('')) {
        expect(kFriendCodeAlphabet.contains(char), isTrue);
      }
    });

    test('n\'utilise jamais les caractères ambigus 0, O, 1, I', () {
      final rng = Random(42);
      for (var i = 0; i < 500; i++) {
        final code = generateFriendCode(random: rng);
        expect(code.contains(RegExp('[0O1I]')), isFalse, reason: code);
      }
    });

    test('deux tirages successifs donnent des codes différents', () {
      final rng = Random(7);
      final codes = List.generate(200, (_) => generateFriendCode(random: rng));
      expect(codes.toSet().length, greaterThan(190));
    });
  });

  group('isValidFriendCode', () {
    test('accepte un code en minuscules avec espaces, après normalisation', () {
      expect(isValidFriendCode('  abc234 '), isTrue);
    });

    test('refuse une longueur incorrecte', () {
      expect(isValidFriendCode('ABC23'), isFalse);
      expect(isValidFriendCode('ABC2345'), isFalse);
    });

    test('refuse les caractères ambigus et les caractères hors alphabet', () {
      expect(isValidFriendCode('ABC0EF'), isFalse);
      expect(isValidFriendCode('ABCIEF'), isFalse);
      expect(isValidFriendCode('ABC-EF'), isFalse);
    });
  });

  test('normalizeFriendCode met en majuscules et retire les espaces', () {
    expect(normalizeFriendCode(' ab cd '), 'AB CD');
  });
}
