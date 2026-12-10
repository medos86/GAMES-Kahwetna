import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

/// Régression #1539 : la carte 8 de pique doit être la Dame (dame = 8 dans chkobbaRankLabel),
/// la carte 9 de pique le Valet. Les fichiers avaient été inversés.
/// Empreintes SHA-256 des images vérifiées visuellement.
void main() {
  const dameSha =
      '96e363aec061f181fa5c94cfd2a6bdbbe3c080527e01b00835975c8154dd5127';
  const valetSha =
      'c310308c07ef95d9fd3b4af2856922866fd1c186b71cc98862ea915b1154aa4a';

  String shaOf(String name) {
    final bytes = File('assets/images/cards_cartoon/$name').readAsBytesSync();
    return sha256.convert(bytes).toString();
  }

  test('pique 8 est la Dame (et non le Valet)', () {
    expect(shaOf('Chkobba_pique_08.webp'), dameSha);
  });

  test('pique 9 est le Valet (et non la Dame)', () {
    expect(shaOf('Chkobba_pique_09.webp'), valetSha);
  });
}
