import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/menu_models.dart';

/// Lit largeur et hauteur d'un WebP VP8 (avec perte) à partir de son en-tête.
({int width, int height}) _webpSize(Uint8List b) {
  // "RIFF" <taille> "WEBP" "VP8 " <taille> <tag 3 octets> <start code 9d 01 2a> <w 2> <h 2>
  final width = (b[26] | (b[27] << 8)) & 0x3fff;
  final height = (b[28] | (b[29] << 8)) & 0x3fff;
  return (width: width, height: height);
}

void main() {
  final file = File(kMenuBackgroundAsset);

  test('le background du menu est référencé et existe', () {
    expect(kMenuBackgroundAsset, 'assets/images/splash_background.webp');
    expect(file.existsSync(), isTrue);
  });

  test('le background est un fichier WebP valide', () {
    final bytes = file.readAsBytesSync();
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
    expect(String.fromCharCodes(bytes.sublist(12, 16)), 'VP8 ');
  });

  test('le background est au format portrait mobile (9:16)', () {
    final size = _webpSize(file.readAsBytesSync());
    expect(size.height, greaterThan(size.width));
    expect(size.height * 9, size.width * 16);
  });
}
