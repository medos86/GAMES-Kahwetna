// Sons du Rami (issue #1437) : chaque action, du joueur comme des adversaires, émet son effet.
import '../../core/audio/sounds.dart';
import '../../game/rami.dart' as rules;

/// Sons à jouer pour passer de [before] à [after]. Une distribution (nouvelle manche) n'est pas
/// listée ici : elle est jouée par le contrôleur, carte par carte, via [Sounds.playDeal].
/// Une pioche (main qui grandit) joue le son de pioche ; une pose ou défausse (main qui rétrécit
/// ou tapis qui s'allonge) joue le son de pose ; la fin de manche joue victoire ou défaite.
List<Sfx> ramiTransitionSounds(
  rules.RamiState before,
  rules.RamiState after, [
  int me = 0,
]) {
  if (identical(before, after)) return const [];
  if (after.round != before.round) return const [];

  var drew = false;
  var played = after.table.length > before.table.length;
  for (var s = 0; s < after.hands.length; s++) {
    final now = after.hands[s].length;
    final was = before.hands[s].length;
    if (now > was) drew = true;
    if (now < was) played = true;
  }

  final sounds = <Sfx>[];
  if (drew) sounds.add(Sfx.draw);
  if (played) sounds.add(Sfx.place);

  final result = after.roundResult;
  final ended = before.roundResult == null && result != null;
  if (ended && result.winner != null) {
    sounds.add(result.winner == me ? Sfx.win : Sfx.lose);
  }
  return sounds;
}
