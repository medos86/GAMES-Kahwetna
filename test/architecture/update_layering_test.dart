import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// La logique de mise à jour vit dans core/ : elle ne doit jamais dépendre de features/ (#1490).
void main() {
  test('core/update n\'importe pas features/', () {
    final dir = Directory('lib/core/update');
    for (final file in dir.listSync().whereType<File>()) {
      expect(
        file.readAsStringSync(),
        isNot(contains('features/')),
        reason: file.path,
      );
    }
  });
}
