import 'package:firebase_database/firebase_database.dart';

/// Vrai si la valeur de `.info/connected` signale une connexion active (#1982).
bool isConnectedValue(Object? value) => value == true;

/// Suivi de la connexion au serveur temps réel. Sert à afficher une coupure
/// dans l'écran d'attente plutôt que de laisser un compte à rebours muet.
abstract interface class ConnectionWatcher {
  Stream<bool> get connected;
}

/// Implémentation Realtime Database, via `.info/connected`.
class RtdbConnectionWatcher implements ConnectionWatcher {
  RtdbConnectionWatcher({required this.db});

  final FirebaseDatabase db;

  @override
  Stream<bool> get connected => db
      .ref('.info/connected')
      .onValue
      .map((event) => isConnectedValue(event.snapshot.value));
}
