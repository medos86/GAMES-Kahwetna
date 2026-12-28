import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Les 3 animations de l'iguane : présentes, déclarées dans le pubspec.
const List<String> reactionAssetNames = [
  'content',
  'fache',
  'surpris',
];

void main() {
  test('chaque animation de réaction existe', () {
    for (final name in reactionAssetNames) {
      expect(
        File('assets/images/iguane/$name.webp').existsSync(),
        isTrue,
        reason: '$name.webp manquant',
      );
    }
  });

  test('le dossier iguane est déclaré dans le pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/images/iguane/'));
  });
}
