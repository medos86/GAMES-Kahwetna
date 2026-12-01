import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/game/chkobba_showcase.dart';

/// Somme des durées de toutes les images (chunks ANMF) d'un WebP animé.
int webpAnimationMs(String path) {
  final bytes = File(path).readAsBytesSync();
  var total = 0;
  var offset = 12; // après « RIFF » + taille + « WEBP »
  while (offset + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final size = ByteData.sublistView(bytes, offset + 4, offset + 8)
        .getUint32(0, Endian.little);
    if (id == 'ANMF') {
      // Payload ANMF : X(3) Y(3) largeur(3) hauteur(3) durée(3) drapeaux(1).
      final at = offset + 8 + 12;
      total += bytes[at] | (bytes[at + 1] << 8) | (bytes[at + 2] << 16);
    }
    offset += 8 + size + (size.isOdd ? 1 : 0);
  }
  return total;
}

void main() {
  group('showcaseFor', () {
    test('aucune prise spéciale : pas de célébration', () {
      expect(showcaseFor(), isNull);
    });

    test('Chkobba : célébration Chkobba', () {
      expect(showcaseFor(chkobba: true), ChkobbaShowcase.chkobba);
    });

    test('7 de carreau : célébration 7', () {
      expect(showcaseFor(haya: true), ChkobbaShowcase.seven);
    });

    test('Chkobba sur le 7 de carreau : la Chkobba prime', () {
      expect(showcaseFor(chkobba: true, haya: true), ChkobbaShowcase.chkobba);
    });

    test('prise ratée : iguane « raté »', () {
      expect(showcaseFor(missed: true), ChkobbaShowcase.missed);
    });
  });

  group('iguane « raté » : durée', () {
    const asset = 'assets/images/chkobba_reactions/lizard_missed.webp';

    test('WebP = missedAnimationDuration', () {
      expect(webpAnimationMs(asset), missedAnimationDuration.inMilliseconds);
    });

    test('vie = animation entière puis fondu', () {
      expect(
        ChkobbaShowcase.missed.lifetime,
        missedAnimationDuration + showcaseExitDuration,
      );
    });

    test('les célébrations courtes gardent 1500 ms', () {
      expect(ChkobbaShowcase.chkobba.lifetime, shortShowcaseLifetime);
      expect(ChkobbaShowcase.seven.lifetime, shortShowcaseLifetime);
    });
  });
}
