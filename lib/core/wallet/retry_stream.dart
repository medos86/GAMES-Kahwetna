import 'dart:async';

/// Rouvre [open] après une erreur, avec un délai doublé à chaque échec (au plus
/// [maxDelay]). L'erreur est transmise à l'abonné ; l'annulation arrête tout.
Stream<T> retryOnError<T>(
  Stream<T> Function() open, {
  Duration firstDelay = const Duration(seconds: 1),
  Duration maxDelay = const Duration(seconds: 30),
}) {
  late final StreamController<T> out;
  StreamSubscription<T>? sub;
  Timer? timer;
  var delay = firstDelay;

  void start() {
    sub = open().listen(
      (value) {
        delay = firstDelay;
        out.add(value);
      },
      onError: (Object error, StackTrace stack) {
        out.addError(error, stack);
        sub?.cancel();
        timer = Timer(delay, start);
        final next = delay * 2;
        delay = next > maxDelay ? maxDelay : next;
      },
      onDone: () => out.close(),
      cancelOnError: true,
    );
  }

  out = StreamController<T>(
    onListen: start,
    onCancel: () {
      timer?.cancel();
      return sub?.cancel();
    },
  );
  return out.stream;
}
