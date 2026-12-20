import 'dart:async';

/// Partage un seul flux source entre plusieurs abonnés (#2068).
///
/// La source n'est ouverte qu'à partir du premier abonné et fermée quand le
/// dernier se désabonne. Un abonné arrivé plus tard reçoit tout de suite la
/// dernière valeur, comme s'il avait écouté depuis le début : l'affichage ne
/// change pas, mais un seul écouteur Firestore reste ouvert.
class ReplayShare<T> {
  ReplayShare(this._open);

  final Stream<T> Function() _open;

  final List<MultiStreamController<T>> _subscribers = [];
  StreamSubscription<T>? _sub;
  T? _last;
  bool _hasLast = false;

  /// Flux pour un abonné. Peut être appelé autant de fois que nécessaire.
  Stream<T> stream() {
    return Stream<T>.multi((controller) {
      if (_hasLast) controller.add(_last as T);
      _subscribers.add(controller);
      _start();
      controller.onCancel = () {
        _subscribers.remove(controller);
        if (_subscribers.isEmpty) _stop();
      };
    });
  }

  void _start() {
    if (_sub != null) return;
    _sub = _open().listen(
      (value) {
        _last = value;
        _hasLast = true;
        for (final c in List.of(_subscribers)) {
          c.add(value);
        }
      },
      onError: (Object error, StackTrace stack) {
        for (final c in List.of(_subscribers)) {
          c.addError(error, stack);
        }
      },
      onDone: () {
        for (final c in List.of(_subscribers)) {
          c.close();
        }
        _subscribers.clear();
        _sub = null;
      },
    );
  }

  void _stop() {
    final sub = _sub;
    _sub = null;
    sub?.cancel();
  }
}
