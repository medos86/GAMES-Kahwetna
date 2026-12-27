import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/multiplayer/firebase_anonymous.dart';
import '../../core/multiplayer/friend_request_service.dart';

/// Délai max d'attente de l'identifiant anonyme (comme les invitations, #1830).
const Duration kRequestUidTimeout = Duration(seconds: 8);

/// Expéditeurs des demandes reçues par [uid] (#1847). Émet toujours une liste :
/// vide si l'identifiant n'arrive pas à temps ou échoue. Chaque abonné reçoit
/// la dernière valeur connue dès l'abonnement.
Stream<List<String>> incomingRequestsFor(
  Future<String?> uid,
  FriendGraph graph,
) {
  List<String>? last;
  return Stream.multi((controller) {
    if (last != null) controller.add(last!);
    final sub = _watchOnce(uid, graph).listen(
      (list) {
        last = list;
        controller.add(list);
      },
      onError: controller.addError,
      onDone: controller.close,
    );
    controller.onCancel = sub.cancel;
    controller.onPause = sub.pause;
    controller.onResume = sub.resume;
  });
}

Stream<List<String>> _watchOnce(
  Future<String?> uid,
  FriendGraph graph,
) async* {
  String? id;
  try {
    id = await uid.timeout(kRequestUidTimeout, onTimeout: () => null);
  } catch (_) {
    id = null;
  }
  if (id == null) {
    yield const <String>[];
    return;
  }
  yield* graph.incomingFrom(id);
}

Stream<List<String>>? _liveRequests;

/// Oublie le flux de l'ancien compte.
void resetLiveIncomingRequests() => _liveRequests = null;

/// Flux réel pour le menu principal, branché sur Firestore. Une seule instance.
Stream<List<String>> liveIncomingRequests() {
  return _liveRequests ??= incomingRequestsFor(
    firebaseAnonymousSignIn(),
    FirestoreFriendGraph(db: FirebaseFirestore.instance),
  );
}
