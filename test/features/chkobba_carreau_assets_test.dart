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
}
