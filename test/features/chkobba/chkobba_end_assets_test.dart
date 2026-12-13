// Issue #1728 : les gifs de fin de partie Chkobba sont des WebP animés
// avec canal alpha (fond transparent).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final name in ['chkobba_win.webp', 'chkobba_lose.webp']) {
    test('$name existe, est un WebP animé avec canal alpha', () {
      final file = File('assets/images/chkobba_end/$name');
      expect(file.existsSync(), isTrue, reason: 'fichier manquant');

      final bytes = Uint8List.fromList(file.readAsBytesSync());
      // En-tête RIFF....WEBP puis chunk VP8X (format étendu).
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
      expect(String.fromCharCodes(bytes.sublist(12, 16)), 'VP8X');

      final flags = bytes[20];
      const animationBit = 0x02;
      const alphaBit = 0x10;
      expect(flags & animationBit, animationBit, reason: 'pas animé');
      expect(flags & alphaBit, alphaBit, reason: 'pas de canal alpha');
    });
  }
}
