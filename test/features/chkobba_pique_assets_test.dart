import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('les 10 cartes pique sont des webp valides (RIFF/WEBP)', () {
    for (var rank = 1; rank <= 10; rank++) {
      final name = 'Chkobba_pique_${rank.toString().padLeft(2, '0')}.webp';
      final bytes = File('assets/images/cards_cartoon/$name').readAsBytesSync();
      expect(bytes.length, greaterThan(12), reason: name);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF', reason: name);
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP', reason: name);
    }
  });

  test('les cartes pique remplacées ne sont pas vides et restent légères', () {
    for (var rank = 1; rank <= 10; rank++) {
      final name = 'Chkobba_pique_${rank.toString().padLeft(2, '0')}.webp';
      final size = File('assets/images/cards_cartoon/$name').lengthSync();
      expect(size, greaterThan(500), reason: name);
      expect(size, lessThan(500 * 1024), reason: name);
    }
  });
}
