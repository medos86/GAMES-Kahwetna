// Journal des coups : l'ordre, le rejeu et l'envoi communs à tous les jeux (#2361).

/// Tient le nombre de coups appliqués et les applique dans l'ordre de leur index.
/// Chaque index n'est appliqué qu'une fois : les doublons sont ignorés et un trou
/// attend le coup manquant.
class MoveLog {
  /// Nombre de coups déjà appliqués : c'est aussi l'index du prochain.
  int applied = 0;

  /// Applique, dans l'ordre, les coups de [moves] qui suivent. [apply] renvoie
  /// false pour s'arrêter (coup refusé, ou partie qui n'est pas prête).
  void replay<T>(
    Iterable<T> moves,
    int Function(T move) indexOf,
    bool Function(T move) apply,
  ) {
    final ordered = [...moves]
      ..sort((a, b) => indexOf(a).compareTo(indexOf(b)));
    for (final move in ordered) {
      final index = indexOf(move);
      if (index < applied) continue;
      if (index != applied || !apply(move)) break;
      applied++;
    }
  }

  /// Envoie un coup déjà appliqué à l'écran : [send] reçoit son index. Si l'envoi
  /// échoue (réseau, index déjà pris), [undo] remet l'état d'avant, le compteur
  /// revient à cet index et l'erreur remonte.
  Future<void> commit(
    Future<void> Function(int index) send, {
    required void Function() undo,
  }) async {
    final index = applied++;
    try {
      await send(index);
    } catch (_) {
      applied = index;
      undo();
      rethrow;
    }
  }
}
