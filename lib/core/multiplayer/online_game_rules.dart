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
