import 'dart:async';

/// Partage un flux entre plusieurs lecteurs (#1840) : une seule souscription à
/// la source, et chaque nouvel abonné reçoit tout de suite la dernière valeur.
/// Ainsi le compteur de l'onglet et la liste des demandes lisent les mêmes données.
class ReplayStream<T> {
  ReplayStream(Stream<T> source) {
    _subscription = source.listen(
      (value) {
        _hasValue = true;
        _last = value;
        _controller.add(value);
      },
      onError: _controller.addError,
      onDone: _controller.close,
    );
  }

  final StreamController<T> _controller = StreamController<T>.broadcast();
  late final StreamSubscription<T> _subscription;
  bool _hasValue = false;
  T? _last;

  /// Flux à écouter autant de fois que nécessaire.
  Stream<T> get stream => Stream<T>.multi((controller) {
        if (_hasValue) controller.add(_last as T);
        final sub = _controller.stream.listen(
          controller.add,
          onError: controller.addError,
          onDone: controller.close,
        );
        controller.onCancel = sub.cancel;
      });

  /// Arrête la souscription à la source et ferme le relais.
  Future<void> dispose() async {
    await _subscription.cancel();
    await _controller.close();
  }
}
