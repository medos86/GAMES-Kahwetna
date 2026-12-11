import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/app/app_identity.dart';

// La version affichée sur le splash doit correspondre à pubspec.yaml (#1605).
void main() {
  test('kAppVersion correspond à version: dans pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match =
        RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec);
    expect(match, isNotNull);
    expect(kAppVersion, match!.group(1));
  });
}
