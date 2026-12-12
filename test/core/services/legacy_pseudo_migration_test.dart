import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Issue #1634 : ancien pseudo en ligne repris une seule fois par le profil.
void main() {
  test('pseudo migré si aucun profil', () async {
    SharedPreferences.setMockInitialValues({
      legacyOnlinePseudoPrefsKey: 'Karim',
    });
    await migrateLegacyOnlinePseudo();
    final profile = await loadProfile();
    expect(profile.name, 'Karim');
    expect(await hasSavedProfile(), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(legacyOnlinePseudoPrefsKey), isFalse);
  });

  test('profil existant conservé', () async {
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

  test('pseudo invalide ignoré', () async {
    SharedPreferences.setMockInitialValues({
      legacyOnlinePseudoPrefsKey: 'ab',
    });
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
