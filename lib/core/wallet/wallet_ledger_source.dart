import 'package:cloud_firestore/cloud_firestore.dart';

import '../multiplayer/firebase_anonymous.dart';
import 'wallet_ledger.dart';

/// Source de l'historique en temps réel (issue #1934). Interface pour tester sans Firebase.
abstract interface class WalletLedgerSource {
  /// Les dernières opérations, de la plus récente à la plus ancienne (max [kLedgerPageSize]).
  Stream<List<WalletLedgerEntry>> watch();
}

/// Historique lu dans `wallets/{uid}/ledger`. Sans uid, la liste reste vide.
class FirestoreWalletLedgerSource implements WalletLedgerSource {
  FirestoreWalletLedgerSource({required this.uid, FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final Future<String?> uid;
  final FirebaseFirestore _db;

  @override
  Stream<List<WalletLedgerEntry>> watch() async* {
    final id = await uid;
    if (id == null) {
      yield const [];
      return;
    }
    yield* _db
        .collection('wallets')
        .doc(id)
        .collection('ledger')
        .orderBy('createdAt', descending: true)
        .limit(kLedgerPageSize)
        .snapshots()
        .map((snap) => snap.docs
            .map((doc) => WalletLedgerEntry.fromMap(doc.data()))
            .toList(growable: false));
  }
}

WalletLedgerSource? _liveLedger;

/// Historique réel, branché sur Firestore et la connexion anonyme. Une seule instance.
WalletLedgerSource liveWalletLedgerSource() =>
    _liveLedger ??= FirestoreWalletLedgerSource(uid: firebaseAnonymousSignIn());
