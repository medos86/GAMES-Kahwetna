import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Issue #2228 : l'application ne demande plus l'âge.
void main() {
  test('aucune question d\'âge dans le code', () {
    final offenders = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => f.readAsStringSync().contains(RegExp('AgeGate|ageGate')))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty);
  });
}
