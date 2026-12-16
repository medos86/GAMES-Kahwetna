import '../../core/i18n/app_language.dart';

/// Titre de fin de partie au Rami selon le rang (1 à 4), dans la langue courante.
String ramiRankTitle(int rank) {
  const keys = ['rankPlace1', 'rankPlace2', 'rankPlace3', 'rankPlace4'];
  return t(keys[rank - 1]);
}
