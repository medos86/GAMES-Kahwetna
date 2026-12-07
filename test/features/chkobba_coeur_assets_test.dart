import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/chkobba/chkobba_card_face.dart';
import 'package:kahwetne/game/chkobba.dart';

void main() {
  test('les 10 cartes cœur sont présentes et sont des webp valides (RIFF/WEBP)', () {
    for (var rank = 1; rank <= 10; rank++) {
      final name = 'Chkobba_coeur_${rank.toString().padLeft(2, '0')}.webp';
      final file = File('assets/images/cards_cartoon/$name');
      expect(file.existsSync(), isTrue, reason: name);
      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(12), reason: name);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF', reason: name);
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP', reason: name);
    }
  });

  test('le chemin des cœurs pointe vers les fichiers remplacés', () {
    for (var rank = 1; rank <= 10; rank++) {
      final path = chkobbaCardAsset(
        ChkobbaCard(suit: ChkobbaSuit.coupes, rank: rank, id: ''),
      );
      expect(File(path).existsSync(), isTrue, reason: path);
    }
  });
}
