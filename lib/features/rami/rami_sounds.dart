// Sons du Rami (issue #1437) : chaque action, du joueur comme des adversaires, émet son effet.
import '../../core/audio/sounds.dart';
import '../../game/rami.dart' as rules;

/// Sons à jouer pour passer de [before] à [after]. Une distribution (nouvelle manche) n'est pas
/// listée ici : elle est jouée par le contrôleur, carte par carte, via [Sounds.playDeal].
/// Une pioche (main qui grandit) joue le son de pioche ; une pose ou défausse (main qui rétrécit
/// ou tapis qui s'allonge) joue le son de pose ; la fin de manche joue victoire ou défaite.
List<Sfx> ramiTransitionSounds(rules.RamiState before, rules.RamiState after) {
  if (identical(before, after)) return const [];
  if (after.round != before.round) return const [];

  final sounds = <Sfx>[];
  final drew = [
    for (var s = 0; s < after.hands.length; s++)
      after.hands[s].length > before.hands[s].length,
  ].any((d) => d);
  final played = [
    for (var s = 0; s < after.hands.length; s++)
      after.hands[s].length < before.hands[s].length,
  ].any((p) => p) ||
      after.table.length > before.table.length;

  if (drew) sounds.add(Sfx.draw);
  if (played) sounds.add(Sfx.place);

  final ended = before.roundResult == null && after.roundResult != null;
  if (ended && after.roundResult!.winner != null) {
    sounds.add(after.roundResult!.winner == 0 ? Sfx.win : Sfx.lose);
  }
  return sounds;
}
