import 'package:cloud_firestore/cloud_firestore.dart';

import '../multiplayer/firebase_anonymous.dart';
import 'wallet_offline.dart';
import 'wallet_state.dart';

/// Source du solde en temps réel (issue #1893). Interface pour tester sans Firebase.
abstract interface class WalletSource {
  Stream<WalletState> watch();
}

/// Solde lu dans Firestore (wallets/{uid}), mis à jour à chaque changement.
/// [uid] vient de la connexion anonyme ; sans uid, le solde reste à zéro.
class FirestoreWalletSource implements WalletSource {
  FirestoreWalletSource({required this.uid, FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final Future<String?> uid;
  final FirebaseFirestore _db;

  @override
  Stream<WalletState> watch() async* {
    final id = await uid;
    if (id == null) {
      yield WalletState.empty;
      return;
    }
    final raw = _db.collection('wallets').doc(id).snapshots().map(
          (snap) => WalletState.fromMap(
            snap.data(),
            fromCache: snap.metadata.isFromCache,
          ),
        );
    yield* withOfflineGrace(raw);
  }
}

WalletSource? _liveWallet;

/// Solde réel, branché sur Firestore et la connexion anonyme. Une seule instance.
WalletSource liveWalletSource() =>
    _liveWallet ??= FirestoreWalletSource(uid: firebaseAnonymousSignIn());
