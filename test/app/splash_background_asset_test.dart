import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/features/menu/menu_models.dart';

/// Lit largeur et hauteur d'un WebP VP8 (avec perte) à partir de son en-tête.
({int width, int height}) _webpSize(Uint8List b) {
  final width = (b[26] | (b[27] << 8)) & 0x3fff;
  final height = (b[28] | (b[29] << 8)) & 0x3fff;
  return (width: width, height: height);
}

void main() {
  final file = File(kSplashBackgroundAsset);

  test('le fond du splash est référencé et existe', () {
    expect(kSplashBackgroundAsset, 'assets/images/background.webp');
    expect(file.existsSync(), isTrue);
  });

  test('le fond du splash est un WebP valide', () {
    final bytes = file.readAsBytesSync();
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
    expect(String.fromCharCodes(bytes.sublist(12, 16)), 'VP8 ');
  });

  test('le fond du splash est au format portrait mobile (9:16)', () {
    final size = _webpSize(file.readAsBytesSync());
    expect(size.height, greaterThan(size.width));
    expect(size.height * 9, size.width * 16);
  });

  test('le splash et le menu utilisent des fonds différents', () {
    // Les iguanes sont sur le splash ; le menu principal garde le désert vide.
    expect(kSplashBackgroundAsset, isNot(kMenuBackgroundAsset));
    expect(kMenuBackgroundAsset, 'assets/images/splash_background.webp');
  });

  test('le splash utilise le fond aux iguanes', () {
    final source =
        File('lib/features/splash/splash_screen.dart').readAsStringSync();
    expect(source.contains('kSplashBackgroundAsset'), isTrue);
    expect(source.contains("'assets/images/splash_background.webp'"), isFalse);
  });
}
