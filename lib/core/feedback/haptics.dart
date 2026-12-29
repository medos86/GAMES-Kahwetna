import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../services/feedback_settings.dart';

/// Événements de jeu qui se sentent dans la main (#2316).
enum Haptic { select, place, draw, invalid, capture, special, turn, win, lose }

/// Force d'une impulsion système.
enum Impulse { selection, light, medium, heavy }

/// Motif de chaque événement : plus c'est rare et important, plus c'est fort.
const hapticPatterns = <Haptic, List<Impulse>>{
  Haptic.select: [Impulse.selection],
  Haptic.place: [Impulse.light],
  Haptic.draw: [Impulse.selection],
  Haptic.invalid: [Impulse.medium, Impulse.medium],
  Haptic.capture: [Impulse.light],
  Haptic.special: [Impulse.medium, Impulse.heavy],
  Haptic.turn: [Impulse.medium],
  Haptic.win: [Impulse.light, Impulse.medium, Impulse.heavy],
  Haptic.lose: [Impulse.heavy],
};

/// Écart entre deux impulsions : sans lui, le téléphone n'en fait sentir qu'une.
const hapticGap = Duration(milliseconds: 110);

/// Seul point d'entrée des vibrations. API système (aucune permission, pas de vibration longue).
class GameHaptics {
  GameHaptics._();

  @visibleForTesting
  static Future<void> Function(Impulse) impact = systemImpact;

  @visibleForTesting
  static Future<void> Function(Duration) wait = Future<void>.delayed;

  static Future<void> systemImpact(Impulse impulse) => switch (impulse) {
        Impulse.selection => HapticFeedback.selectionClick(),
        Impulse.light => HapticFeedback.lightImpact(),
        Impulse.medium => HapticFeedback.mediumImpact(),
        Impulse.heavy => HapticFeedback.heavyImpact(),
      };

  /// Joue le motif de [event] si les vibrations sont activées. Jamais bloquant.
  static Future<void> play(Haptic event) async {
    if (!vibrationEnabled.value) return;
    try {
      var first = true;
      for (final impulse in hapticPatterns[event]!) {
        if (!first) await wait(hapticGap);
        first = false;
        await impact(impulse);
      }
    } catch (e) {
      debugPrint('Vibration indisponible : $e');
    }
  }

  /// Fin de manche ou de partie, vue du joueur.
  static Future<void> end({required bool won}) =>
      play(won ? Haptic.win : Haptic.lose);
}
