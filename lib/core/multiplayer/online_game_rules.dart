/// Règles d'un jeu en ligne, indépendantes du transport (#2045).
///
/// [S] : état du jeu. [M] : coup joué. [R] : raison de refus d'un coup.
/// Ajouter un jeu en ligne = implémenter cette interface.
abstract interface class OnlineGameRules<S, M, R> {
  /// Null si le coup est légal, sinon la raison du refus.
  R? validate(S state, M move);

  /// Applique un coup déjà validé. Doit être déterministe : chaque appareil
  /// obtient le même état à partir du même coup.
  S apply(S state, M move);

  /// Vrai quand la partie est terminée.
  bool isOver(S state);
}
