import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Vérifie que les WebP animés du Chkobba sont présents et à fond transparent.
/// Format RIFF/WEBP : chunk VP8X (flags : bit 0x10 = alpha) et chunk ANIM.
void main() {
  const files = [
    'assets/images/chkobba_reactions/chkobba_logo.webp',
    'assets/images/chkobba_reactions/lizard_seven.webp',
  ];

  String fourCC(Uint8List bytes, int at) =>
      String.fromCharCodes(bytes.sublist(at, at + 4));

  for (final path in files) {
    test('$path : WebP animé avec canal alpha', () {
      final file = File(path);
      expect(file.existsSync(), isTrue);
      final bytes = file.readAsBytesSync();

      expect(fourCC(bytes, 0), 'RIFF');
      expect(fourCC(bytes, 8), 'WEBP');
      expect(fourCC(bytes, 12), 'VP8X');
      expect(bytes[20] & 0x10, 0x10, reason: 'flag alpha absent');
      expect(bytes[20] & 0x02, 0x02, reason: 'flag animation absent');
      expect(bytes.length, lessThan(3 * 1024 * 1024));
    });
  }
}
