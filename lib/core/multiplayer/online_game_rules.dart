import '../../game/common.dart';
import 'move_envelope.dart';

/// Règles d'un jeu en ligne, indépendantes du transport (#2045, #2051).
///
/// [S] : état du jeu. [M] : coup joué. [R] : raison de refus d'un coup.
/// [E] : résultat complet d'un coup (nouvel état + détails pour l'écran).
/// Ajouter un jeu en ligne = implémenter cette interface.
abstract interface class OnlineGameRules<S, M, R, E> {
  /// Null si le coup est légal, sinon la raison du refus.
  R? validate(S state, M move);

  /// Applique un coup déjà validé et renvoie son résultat complet.
  /// Doit être déterministe : chaque appareil obtient le même résultat.
  E apply(S state, M move);

  /// Le nouvel état contenu dans un résultat.
  S stateOf(E result);

  /// Vrai quand la partie est terminée.
  bool isOver(S state);
}

/// Règles d'un jeu à sièges branché sur la synchronisation générique (#2361).
/// Le coup est une enveloppe et le résultat est le nouvel état.
abstract class SeatGameRules<S>
    implements OnlineGameRules<S, MoveEnvelope, String, S> {
  const SeatGameRules();

  /// Siège qui doit jouer, ou null si personne.
  int? turnOf(S state);

  /// Vrai si le siège [seat] peut jouer maintenant. Par défaut : à son tour.
  bool canAct(S state, int seat) => turnOf(state) == seat;

  /// Vrai quand la partie attend une étape propre à cet appareil (récapitulatif
  /// de manche) : les coups reçus patientent jusqu'à [GameSync.resume].
  bool isWaiting(S state) => false;

  /// L'étape locale attendue, identique sur tous les appareils.
  S advance(S state) => state;

  @override
  S stateOf(S result) => result;
}

/// Coup qu'un bot veut jouer, au format de l'enveloppe.
typedef BotMove = ({String kind, Map<String, Object?> payload});

/// Jeu dont les places libres peuvent être tenues par des bots (#2363).
abstract class BotGameRules<S> extends SeatGameRules<S> {
  const BotGameRules();

  /// Coups du bot dont c'est le tour, à jouer dans l'ordre. [random] est le même
  /// sur tous les appareils pour un même coup.
  List<BotMove> botMoves(
    S state, {
    required AiLevel level,
    required RandomDouble random,
  });
}
