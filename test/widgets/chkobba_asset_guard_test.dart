import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';
import 'package:kahwetne/widgets/chkobba_showcase_overlay.dart';

// #1661 : garde-fou contre le retour d'une ancienne animation (#1591).
// Chaque GIF/WebP doit être animé, transparent (alpha) et de durée complète.
int _flags(Uint8List bytes) => bytes[20];

int _animMs(Uint8List bytes) {
  var total = 0;
  var offset = 12;
  while (offset + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final size = ByteData.sublistView(bytes, offset + 4, offset + 8)
        .getUint32(0, Endian.little);
    if (id == 'ANMF') {
      final at = offset + 8 + 12;
      total += bytes[at] | (bytes[at + 1] << 8) | (bytes[at + 2] << 16);
    }
    offset += 8 + size + (size.isOdd ? 1 : 0);
  }
  return total;
}

void main() {
  for (final showcase in ChkobbaShowcase.values) {
    final asset = ChkobbaShowcaseOverlay.assetFor(showcase);

    test('${showcase.name} : WebP animé et transparent', () {
      final bytes = File(asset).readAsBytesSync();
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
      final flags = _flags(bytes);
      expect(flags & 0x02, isNonZero, reason: 'animation absente');
      expect(flags & 0x10, isNonZero, reason: 'fond non transparent');
    });

    test('${showcase.name} : durée d animation = durée affichée', () {
      final bytes = File(asset).readAsBytesSync();
      expect(_animMs(bytes), showcaseAnimationDuration.inMilliseconds);
      expect(
        showcase.lifetime.inMilliseconds,
        greaterThan(_animMs(bytes)),
      );
    });
  }
}
