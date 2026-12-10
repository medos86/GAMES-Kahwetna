import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Découpage des jeux en fichiers `part` (#1489) : l'IA vit dans un fichier à part,
/// rattaché à sa bibliothèque. Ce test garde le lien cohérent.
void main() {
  const splits = {
    'lib/game/rami.dart': [
      'lib/game/rami_ai.dart',
      'lib/game/rami_melds.dart',
      'lib/game/rami_round.dart',
    ],
    'lib/game/coinche.dart': [
      'lib/game/coinche_ai.dart',
      'lib/game/coinche_rules.dart',
    ],
  };

  splits.forEach((library, parts) {
    final libraryName = library.split('/').last;
    for (final part in parts) {
      final partName = part.split('/').last;

      test('$part est rattaché à $libraryName', () {
        expect(
          File(library).readAsStringSync(),
          contains("part '$partName';"),
        );
        expect(
          File(part).readAsStringSync().trimLeft(),
          startsWith("part of '$libraryName';"),
        );
      });
    }
  });
}
