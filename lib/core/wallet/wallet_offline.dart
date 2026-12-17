import 'dart:async';

import 'wallet_state.dart';

/// Délai avant d'annoncer « hors connexion » (issue #1908).
///
/// Firestore répond d'abord avec le cache, puis avec le serveur. Le cache s'affiche
/// tout de suite ; le message « hors connexion » n'apparaît que si le serveur
/// ne répond pas dans ce délai.
const Duration kOfflineGrace = Duration(seconds: 3);

/// Transforme le flux brut (cache puis serveur) en flux avec `fromCache` fiable.
///
/// - Une valeur du serveur est émise telle quelle, en ligne.
/// - Une valeur du cache est émise tout de suite, en ligne, puis marquée hors
///   connexion si aucune valeur serveur n'arrive avant [grace].
Stream<WalletState> withOfflineGrace(
  Stream<WalletState> raw, {
  Duration grace = kOfflineGrace,
}) {
  late final StreamController<WalletState> out;
  StreamSubscription<WalletState>? sub;
  Timer? timer;
  WalletState? lastCache;

  out = StreamController<WalletState>(
    onListen: () {
      sub = raw.listen(
        (state) {
          timer?.cancel();
          if (!state.fromCache) {
            lastCache = null;
            out.add(state.withFromCache(false));
            return;
          }
          lastCache = state;
          out.add(state.withFromCache(false));
          timer = Timer(grace, () {
            final cached = lastCache;
            if (cached != null && !out.isClosed) {
              out.add(cached.withFromCache(true));
            }
          });
        },
        onError: out.addError,
        onDone: () {
          timer?.cancel();
          out.close();
        },
      );
    },
    onCancel: () {
      timer?.cancel();
      return sub?.cancel();
    },
  );
  return out.stream;
}
