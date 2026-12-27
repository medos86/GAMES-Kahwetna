import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/i18n/app_language.dart';
import 'package:kahwetne/core/services/feedback_settings.dart';
import 'package:kahwetne/core/services/local_data.dart';
import 'package:kahwetne/core/services/profile_store.dart';
import 'package:kahwetne/core/services/terms_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('efface les données du joueur et garde les réglages appareil', () async {
    SharedPreferences.setMockInitialValues({
      profileNamePrefsKey: 'Sfaxi_Lion',
      profileOnlineIdPrefsKey: 'id',
      'recent_opponents_v1': '[]',
      'active_room_code': 'ABCD',
      soundEnabledPrefsKey: false,
      languagePrefsKey: 'ar',
      TermsService.versionKey: kTermsVersion,
    });
    soundEnabled.value = false;
    var cacheCleared = false;

    await clearPlayerData(clearCache: () async => cacheCleared = true);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {languagePrefsKey, TermsService.versionKey});
    expect(soundEnabled.value, isTrue);
    expect(cacheCleared, isTrue);
  });

  test('un cache Firestore indisponible ne bloque pas', () async {
    await expectLater(clearFirestoreCache(), completes);
  });
}
