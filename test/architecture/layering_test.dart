import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde-fou d'architecture (#1490) : les couches partagées ne dépendent jamais
/// des écrans (`features/`). Les modèles communs vivent dans `core/`.
void main() {
  final importFeatures = RegExp(
    r'''^\s*(import|export)\s+['"](package:kahwetne/features/|(\.\./)+features/|features/)''',
    multiLine: true,
  );

  List<File> dartFilesUnder(String dir) => Directory(dir)
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  for (final layer in ['lib/core', 'lib/widgets', 'lib/game']) {
    test('$layer ne dépend pas de features/', () {
      final offenders = [
        for (final f in dartFilesUnder(layer))
          if (importFeatures.hasMatch(f.readAsStringSync())) f.path,
      ];
      expect(offenders, isEmpty, reason: 'Imports interdits : $offenders');
    });
  }

  test('le détecteur reconnaît un import interdit (test du test)', () {
    expect(
      importFeatures.hasMatch("import '../features/menu/menu_models.dart';"),
      isTrue,
    );
    expect(
      importFeatures.hasMatch("import '../core/menu/menu_models.dart';"),
      isFalse,
    );
  });
}
