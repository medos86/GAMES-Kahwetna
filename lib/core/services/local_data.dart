import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../i18n/app_language.dart';
import 'ad_consent.dart';
import 'ad_free_service.dart';
import 'card_animations.dart';
import 'feedback_settings.dart';
import 'reaction_stickers.dart';
import 'terms_service.dart';

/// Réglages de l'appareil, sans donnée de joueur : gardés après suppression du compte.
const Set<String> keptAfterAccountDeletion = {
  languagePrefsKey,
  TermsService.versionKey,
  TermsService.dateKey,
  ConsentService.prefsKey,
};

/// Efface le cache Firestore (documents de l'ancien compte). Best effort.
Future<void> clearFirestoreCache() async {
  try {
    final firestore = FirebaseFirestore.instance;
    await firestore.terminate();
    await firestore.clearPersistence();
  } catch (_) {
    // Firebase absent ou cache occupé : les données locales sont déjà effacées.
  }
}

/// Efface toutes les données locales du joueur, puis relit les réglages par défaut.
Future<void> clearPlayerData({
  Future<void> Function() clearCache = clearFirestoreCache,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys().toList()) {
      if (!keptAfterAccountDeletion.contains(key)) await prefs.remove(key);
    }
    await loadCardAnimations();
    await loadReactionStickers();
    await loadFeedbackSettings();
    await AdFreeService.instance.load();
  } catch (_) {
    // Préférences indisponibles : on efface au moins le cache.
  }
  await clearCache();
}
