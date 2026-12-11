import 'dart:math';

import 'chkobba.dart';
import 'common.dart';

/// Temps accordé pour jouer son tour en ligne (issue « minuteur de tour »).
const chkobbaTurnLimit = Duration(seconds: 15);

/// Nombre de secondes restantes à partir duquel le signal sonore retentit.
const chkobbaWarningSeconds = 3;

/// Secondes restantes affichées, arrondies au-dessus et bornées à [0, 15].
int secondsUntil(Duration remaining) {
  final ms = remaining.inMilliseconds;
  if (ms <= 0) return 0;
  final seconds = (ms / 1000).ceil();
  return seconds.clamp(0, chkobbaTurnLimit.inSeconds);
}

/// Coup joué à la place d'un joueur resté silencieux : une carte et, si elle peut prendre,
/// une prise. [tableIds] est vide quand la carte est simplement posée.
class AutoMove {
  const AutoMove(this.cardId, this.tableIds);

  final String cardId;
  final List<String> tableIds;
}

/// Carte tirée au hasard dans la main de [who], avec sa prise tirée au hasard si elle peut prendre.
/// Renvoie null si la main est vide.
AutoMove? autoMoveFor(ChkobbaState state, Player who, Random random) {
  final hand = state.hands[who]!;
  if (hand.isEmpty) return null;
  final card = hand[random.nextInt(hand.length)];
  final options = getCaptureOptions(state, who, card.id);
  if (options.isEmpty) return AutoMove(card.id, const []);
  final option = options[random.nextInt(options.length)];
  return AutoMove(card.id, [for (final c in option) c.id]);
}

/// Pénalité d'un coup automatique : la prise (cartes ramassées et carte jouée) revient à
/// l'autre joueur, ainsi que la chkobba éventuelle. Sans prise, le résultat ne change pas.
ChkobbaMoveResult penalizeAutoCapture(
  ChkobbaMoveResult result, {
  required ChkobbaState before,
  required Player who,
  required String cardId,
}) {
  if (result.captured.isEmpty) return result;
  final played = before.hands[who]!.firstWhere((c) => c.id == cardId);
  final take = [...result.captured, played];
  final takeIds = take.map((c) => c.id).toSet();
  final rival = other(who);
  final s = result.state;

  final won = {
    ...s.won,
    who: s.won[who]!.where((c) => !takeIds.contains(c.id)).toList(),
    rival: [...s.won[rival]!, ...take],
  };
  final chkobbas = result.chkobba
      ? {
          ...s.chkobbas,
          who: s.chkobbas[who]! - 1,
          rival: s.chkobbas[rival]! + 1,
        }
      : s.chkobbas;

  return ChkobbaMoveResult(
    state: s.copyWith(won: won, chkobbas: chkobbas, lastCapturer: rival),
    captured: result.captured,
    chkobba: result.chkobba,
    haya: result.haya,
  );
}
