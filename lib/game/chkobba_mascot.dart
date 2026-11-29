// Mascotte GIF du Chkobba (remplace les stickers BD). Dart pur : aucun import Flutter.

import 'common.dart';

/// Nombre maximum d'apparitions de la mascotte par manche.
const int mascotMaxPerRound = 5;

/// Nombre de prises à attendre entre deux apparitions.
const int mascotCapturesBetween = 2;

/// Humeur de l'adversaire, qui décide de la transparence de la mascotte.
enum MascotMood { neutral, happy, angry }

/// Adversaire très content (Chkobba ou 7AYA de sa part), fâché (du joueur), sinon neutre.
MascotMood opponentMascotMood({Player? chkobba, Player? haya}) {
  if (chkobba == Player.opponent || haya == Player.opponent) {
    return MascotMood.happy;
  }
  if (chkobba == Player.player || haya == Player.player) {
    return MascotMood.angry;
  }
  return MascotMood.neutral;
}

/// La mascotte devient transparente quand l'adversaire est fâché ou très content.
bool mascotIsTransparent(MascotMood mood) => mood != MascotMood.neutral;

/// Décide, prise après prise, quand la mascotte apparaît : au plus [mascotMaxPerRound] fois par manche.
class MascotSchedule {
  MascotSchedule();

  int _shown = 0;
  int _sinceLast = mascotCapturesBetween;

  /// Nombre d'apparitions dans la manche en cours.
  int get shown => _shown;

  /// À appeler à chaque prise. Renvoie vrai si la mascotte doit apparaître.
  bool onCapture() {
    _sinceLast++;
    if (_shown >= mascotMaxPerRound || _sinceLast < mascotCapturesBetween) {
      return false;
    }
    _shown++;
    _sinceLast = 0;
    return true;
  }

  /// Nouvelle manche : compteur remis à zéro.
  void reset() {
    _shown = 0;
    _sinceLast = mascotCapturesBetween;
  }
}
