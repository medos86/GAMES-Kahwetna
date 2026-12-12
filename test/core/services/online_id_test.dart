import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #1635 : identifiant interne du joueur en ligne, jamais affiché.
void main() {
  test('créé une fois, relu ensuite', () async {
    SharedPreferences.setMockInitialValues({});
    final first = await ensureOnlineId(random: Random(1));
    final second = await ensureOnlineId(random: Random(2));
    expect(second, first);
  });

  test('format : 12 caractères minuscules et chiffres', () async {
    SharedPreferences.setMockInitialValues({});
    final id = await ensureOnlineId(random: Random(3));
    expect(RegExp(r'^[a-z0-9]{12}$').hasMatch(id), isTrue);
  });

  test('deux joueurs ont deux identifiants', () async {
    SharedPreferences.setMockInitialValues({});
    final a = await ensureOnlineId(random: Random(4));
    SharedPreferences.setMockInitialValues({});
    final b = await ensureOnlineId(random: Random(5));
    expect(a, isNot(b));
  });

  test('valeur stockée invalide : remplacée', () async {
    SharedPreferences.setMockInitialValues({profileOnlineIdPrefsKey: 'x'});
    final id = await ensureOnlineId(random: Random(6));
    expect(id, isNot('x'));
    expect(RegExp(r'^[a-z0-9]{12}$').hasMatch(id), isTrue);
  });

  test('identifiant sauvegardé à côté du profil', () async {
    SharedPreferences.setMockInitialValues({
      profileNamePrefsKey: 'Sfaxi_Lion',
      profileAvatarPrefsKey: 'lion',
    });
    final id = await ensureOnlineId(random: Random(7));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(profileOnlineIdPrefsKey), id);
    expect((await loadProfile()).name, 'Sfaxi_Lion');
  });
}
