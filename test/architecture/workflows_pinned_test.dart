import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde-fou CI (issue #1997) : chaque `uses:` des workflows doit être épinglé
/// sur un SHA de commit complet (40 caractères hexadécimaux), pas sur un tag
/// mutable comme `@v4`.
final _sha = RegExp(r'^[0-9a-f]{40}$');

void main() {
  test('toutes les actions des workflows sont épinglées par SHA', () {
    final dir = Directory('.github/workflows');
    final files = dir.listSync().whereType<File>();
    final unpinned = <String>[];
    for (final file in files) {
      if (!file.path.endsWith('.yml')) continue;
      for (final line in file.readAsLinesSync()) {
        final match = RegExp(r'uses:\s*(\S+)').firstMatch(line);
        if (match == null) continue;
        final ref = match.group(1)!;
        final sha = ref.split('@').last;
        if (!ref.contains('@') || !_sha.hasMatch(sha)) {
          unpinned.add('${file.path}: $ref');
        }
      }
    }
    expect(unpinned, isEmpty);
  });
}
