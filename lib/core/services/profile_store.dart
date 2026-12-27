import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../avatars/avatar_catalog.dart';
import 'pseudo.dart';

/// Profil local du joueur (issue #542) : pseudo et avatar, gardés sur l'appareil.
class PlayerProfile {
  const PlayerProfile({required this.name, required this.avatarId});

  final String name;
  final String avatarId;

  /// Avatar correspondant à [avatarId], avec repli si l'identifiant est inconnu.
  Avatar get avatar => avatarById(avatarId);
}

const profileNamePrefsKey = 'kahwetne.profile.name';
const profileAvatarPrefsKey = 'kahwetne.profile.avatarId';

/// Profil utilisé tant qu'aucun profil n'est sauvegardé.
const PlayerProfile defaultProfile = PlayerProfile(
  name: '',
  avatarId: 'cat',
);

/// Vrai si un profil a déjà été sauvegardé sur cet appareil.
Future<bool> hasSavedProfile() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(profileAvatarPrefsKey);
  } catch (_) {
    return false;
  }
}

/// Relit le profil sauvegardé. Sans préférence lisible, retourne [defaultProfile].
Future<PlayerProfile> loadProfile() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(profileNamePrefsKey);
    final avatarId = prefs.getString(profileAvatarPrefsKey);
    return PlayerProfile(
      name: name ?? defaultProfile.name,
      avatarId: avatarId ?? defaultProfile.avatarId,
    );
  } catch (_) {
    return defaultProfile;
  }
}

/// Sauvegarde le profil. En cas d'échec, le profil reste valable pour la session.
Future<void> saveProfile(PlayerProfile profile) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(profileNamePrefsKey, profile.name);
    await prefs.setString(profileAvatarPrefsKey, profile.avatarId);
  } catch (_) {
    // Préférence non sauvegardée : le profil vaut pour la session en cours.
  }
}

/// Efface le profil de l'appareil (#2243) : après suppression du compte,
/// un nouveau pseudo peut être choisi.
Future<void> clearProfile() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(profileNamePrefsKey);
    await prefs.remove(profileAvatarPrefsKey);
  } catch (_) {
    // Préférences indisponibles : le profil reste tel quel.
  }
}

/// Ancienne clé du pseudo en ligne, remplacée par le profil (#1634).
const legacyOnlinePseudoPrefsKey = 'online_pseudo';

/// Migration unique (#1634) : l'ancien pseudo en ligne devient le pseudo du profil
/// s'il n'y en a pas encore et s'il passe les règles actuelles ; la clé est ensuite effacée.
Future<void> migrateLegacyOnlinePseudo() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(legacyOnlinePseudoPrefsKey);
    if (legacy == null) return;
    final name = legacy.trim();
    final hasProfile = prefs.containsKey(profileAvatarPrefsKey);
    if (!hasProfile && validatePseudo(name) == null) {
      await prefs.setString(profileNamePrefsKey, name);
      await prefs.setString(profileAvatarPrefsKey, defaultProfile.avatarId);
    }
    await prefs.remove(legacyOnlinePseudoPrefsKey);
  } catch (_) {
    // Pas de préférence lisible : l'ancienne valeur reste sans effet.
  }
}

/// Identifiant interne du joueur en ligne (#1635) : créé une fois, jamais affiché.
const profileOnlineIdPrefsKey = 'kahwetne.profile.onlineId';
const _onlineIdChars = 'abcdefghijklmnopqrstuvwxyz0123456789';
const _onlineIdLength = 12;
final RegExp _onlineIdPattern = RegExp(r'^[a-z0-9]{12}$');

String _randomOnlineId(Random random) {
  return List.generate(
    _onlineIdLength,
    (_) => _onlineIdChars[random.nextInt(_onlineIdChars.length)],
  ).join();
}

/// Identifiant interne stable de ce joueur, relu d'une session à l'autre (#1635).
/// Il sert à distinguer deux joueurs au même pseudo ; il n'est affiché nulle part.
Future<String> ensureOnlineId({Random? random}) async {
  final rng = random ?? Random.secure();
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(profileOnlineIdPrefsKey);
    if (saved != null && _onlineIdPattern.hasMatch(saved)) return saved;
    final id = _randomOnlineId(rng);
    await prefs.setString(profileOnlineIdPrefsKey, id);
    return id;
  } catch (_) {
    // Préférence illisible : identifiant valable pour cette session seulement.
    return _randomOnlineId(rng);
  }
}
