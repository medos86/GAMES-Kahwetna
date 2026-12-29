import 'package:flutter/foundation.dart';

import '../audio/sounds.dart';
import 'haptics.dart';

/// Retour tactile et sonore d'une capture (#913).
///
/// Capture simple : une petite vibration. Chkobba ou 7AYA : double vibration
/// accompagnée d'un petit son.
class CaptureFeedback {
  CaptureFeedback._();

  @visibleForTesting
  static Future<void> Function(Sfx) playSound = Sounds.play;

  /// Joue le retour d'une capture. [special] vaut vrai pour Chkobba ou 7AYA.
  static Future<void> onCapture({required bool special}) async {
    // Le son part avant : il ne doit pas attendre la seconde impulsion.
    final sound = special ? playSound(Sfx.capture) : null;
    await GameHaptics.play(special ? Haptic.special : Haptic.capture);
    try {
      await sound;
    } catch (e) {
      debugPrint('Retour de capture indisponible : $e');
    }
  }
}
