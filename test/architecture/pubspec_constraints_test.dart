import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Garde-fou des versions (issue #1996) : aucune dépendance nouvelle ne doit être
/// déclarée en `any`. Les dépendances listées dans [_remainingAny] sont connues
/// et seront contraintes quand le lock sera régénéré avec `flutter pub get`.
/// Retirer un nom de cette liste une fois sa contrainte posée.
const _remainingAny = <String>{
  'google_mobile_ads',
  'firebase_core',
  'firebase_auth',
  'firebase_database',
  'cloud_firestore',
  'cloud_functions',
  'firebase_remote_config',
  'package_info_plus',
  'url_launcher',
  'fake_async',
};

void main() {
  test('pas de nouvelle dépendance sans contrainte de version (any)', () {
    final lines = File('pubspec.yaml').readAsLinesSync();
    final anyDeps = <String>[];
    for (final line in lines) {
      final match = RegExp(r'^  ([a-z_]+): any\s*$').firstMatch(line);
      if (match != null) anyDeps.add(match.group(1)!);
    }
    final unexpected = anyDeps.where((d) => !_remainingAny.contains(d));
    const hint = 'Donner une contrainte ^x.y.z.';
    expect(
      unexpected,
      isEmpty,
      reason: 'Dépendances en any non listées : $unexpected. $hint',
    );
  });

  test('les dépendances déjà verrouillées ont une contrainte ^', () {
    final content = File('pubspec.yaml').readAsStringSync();
    const names = [
      'flutter_soloud',
      'flutter_svg',
      'shared_preferences',
      'flutter_lints',
    ];
    for (final name in names) {
      final pattern = RegExp('^  $name: \\^', multiLine: true);
      expect(content, contains(pattern), reason: name);
    }
  });

  test('flutter_soloud reste en 4.x (compatible avec meta épinglé par le SDK, #2028)', () {
    final content = File('pubspec.yaml').readAsStringSync();
    final pattern = RegExp(
      r'^  flutter_soloud: \^4\.\d+\.\d+\s*$',
      multiLine: true,
    );
    expect(content, contains(pattern));
  });
}
