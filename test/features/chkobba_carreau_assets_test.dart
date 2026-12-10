import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_card_face.dart';

void main() {
  test('cartes carreau et pique 10 présentes en webp', () {
    for (final name in [
      'Chkobba_carreau_01.webp',
      'Chkobba_carreau_02.webp',
      'Chkobba_carreau_03.webp',
      'Chkobba_carreau_08.webp',
      'Chkobba_carreau_09.webp',
      'Chkobba_pique_10.webp',
    ]) {
      final file = File('assets/images/cards_cartoon/$name');
      expect(file.existsSync(), isTrue, reason: name);
      expect(file.lengthSync(), greaterThan(0), reason: name);
    }
  });

  test('chaque chemin chkobba webp existe', () {
    for (final path in chkobbaCardAssets()) {
      expect(path.endsWith('.webp'), isTrue, reason: path);
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });

  test('les 10 cartes carreau sont des webp valides (RIFF/WEBP)', () {
    for (var rank = 1; rank <= 10; rank++) {
      final name = 'Chkobba_carreau_${rank.toString().padLeft(2, '0')}.webp';
      final bytes = File('assets/images/cards_cartoon/$name').readAsBytesSync();
      expect(bytes.length, greaterThan(12), reason: name);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF', reason: name);
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP', reason: name);
    }
  });
}
