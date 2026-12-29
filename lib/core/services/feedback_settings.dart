import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../feedback/haptics.dart';

/// Réglages « Sons » et « Vibrations » (#2244). Activés par défaut.
final ValueNotifier<bool> soundEnabled = ValueNotifier(true);
final ValueNotifier<bool> vibrationEnabled = ValueNotifier(true);

/// Effets lumineux des plateaux, activés par défaut.
final ValueNotifier<bool> boardLights = ValueNotifier(true);

const boardLightsPrefsKey = 'kahwetne.board_lights';
const soundEnabledPrefsKey = 'kahwetne.sound';
const vibrationEnabledPrefsKey = 'kahwetne.vibration';

/// Relit les réglages sauvegardés. Sans préférence lisible, tout reste activé.
Future<void> loadFeedbackSettings() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    soundEnabled.value = prefs.getBool(soundEnabledPrefsKey) ?? true;
    vibrationEnabled.value = prefs.getBool(vibrationEnabledPrefsKey) ?? true;
    boardLights.value = prefs.getBool(boardLightsPrefsKey) ?? true;
  } catch (_) {
    soundEnabled.value = true;
    vibrationEnabled.value = true;
    boardLights.value = true;
  }
}

Future<void> setSoundEnabled(bool enabled) async {
  soundEnabled.value = enabled;
  await _save(soundEnabledPrefsKey, enabled);
}

Future<void> setVibrationEnabled(bool enabled) async {
  vibrationEnabled.value = enabled;
  // Aperçu immédiat à l'activation (#2316).
  if (enabled) await GameHaptics.play(Haptic.select);
  await _save(vibrationEnabledPrefsKey, enabled);
}

Future<void> setBoardLights(bool enabled) async {
  boardLights.value = enabled;
  await _save(boardLightsPrefsKey, enabled);
}

Future<void> _save(String key, bool value) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  } catch (_) {
    // Préférence non sauvegardée : le réglage vaut pour la session en cours.
  }
}

/// Petite vibration de sélection, seulement si les vibrations sont activées.
Future<void> selectionHaptic() => GameHaptics.play(Haptic.select);
