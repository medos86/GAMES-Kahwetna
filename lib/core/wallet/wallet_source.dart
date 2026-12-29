import 'package:cloud_firestore/cloud_firestore.dart';

import '../multiplayer/firebase_anonymous.dart';
import 'replay_share.dart';
import 'retry_stream.dart';
import 'wallet_offline.dart';
import 'wallet_state.dart';

/// Source du solde en temps réel (issue #1893). Interface pour tester sans Firebase.
abstract interface class WalletSource {
  Stream<WalletState> watch();
}

/// Solde lu dans Firestore (wallets/{uid}), mis à jour à chaque changement.
/// L'uid vient de la connexion anonyme ; sans uid, le solde reste à zéro.
class FirestoreWalletSource implements WalletSource {
  FirestoreWalletSource({required this.signIn, FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance {
    _shared = ReplayShare<WalletState>(() => retryOnError(_open));
  }

  /// Rappelé à chaque nouvelle tentative (premier lancement sans réseau).
  final Future<String?> Function() signIn;
  final FirebaseFirestore _db;

  /// Un seul écouteur Firestore, partagé par la barre de solde, le
  /// portefeuille et le panneau de coût (#2068).
  late final ReplayShare<WalletState> _shared;

  @override
  Stream<WalletState> watch() => _shared.stream();

  Stream<WalletState> _open() async* {
    final id = await signIn();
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

/// Oublie le solde de l'ancien compte.
void resetLiveWalletSource() => _liveWallet = null;

/// Solde réel, branché sur Firestore et la connexion anonyme. Une seule instance.
WalletSource liveWalletSource() =>
    _liveWallet ??= FirestoreWalletSource(signIn: firebaseAnonymousSignIn);
