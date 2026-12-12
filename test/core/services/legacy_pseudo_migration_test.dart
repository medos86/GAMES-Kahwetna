import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #1634 : l'ancien pseudo en ligne est repris une seule fois par le profil.
void main() {
  test('ancien pseudo valide, sans profil : devient le profil, clé effacée', () async {
    SharedPreferences.setMockInitialValues({legacyOnlinePseudoPrefsKey: 'Karim'});
    await migrateLegacyOnlinePseudo();
    final profile = await loadProfile();
    expect(profile.name, 'Karim');
    expect(await hasSavedProfile(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(legacyOnlinePseudoPrefsKey), isFalse);
  });

  test('profil déjà présent : il n\'est pas remplacé, clé effacée', () async {
    SharedPreferences.setMockInitialValues({
      legacyOnlinePseudoPrefsKey: 'Karim',
      profileNamePrefsKey: 'Sfaxi_Lion',
      profileAvatarPrefsKey: 'lion',
    });
    await migrateLegacyOnlinePseudo();
    expect((await loadProfile()).name, 'Sfaxi_Lion');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(legacyOnlinePseudoPrefsKey), isFalse);
  });

  test('ancien pseudo qui ne passe plus les règles : ignoré, clé effacée', () async {
    SharedPreferences.setMockInitialValues({legacyOnlinePseudoPrefsKey: 'ab'});
    await migrateLegacyOnlinePseudo();
    expect(await hasSavedProfile(), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(legacyOnlinePseudoPrefsKey), isFalse);
  });

  test('aucune ancienne clé : aucun effet', () async {
    SharedPreferences.setMockInitialValues({});
    await migrateLegacyOnlinePseudo();
    expect(await hasSavedProfile(), isFalse);
  });
}
