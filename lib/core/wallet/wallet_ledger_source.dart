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
      : _injected = db;

  final Future<String?> uid;
  final FirebaseFirestore? _injected;

  @override
  Stream<List<WalletLedgerEntry>> watch() async* {
    final id = await uid;
    if (id == null) {
      yield const [];
      return;
    }
    final db = _injected ?? FirebaseFirestore.instance;
    yield* db
        .collection('wallets')
        .doc(id)
        .collection('ledger')
        .orderBy('createdAt', descending: true)
        .limit(kLedgerPageSize)
        .snapshots()
        .map((snap) => ledgerEntriesFromMaps(snap.docs.map((d) => d.data())));
  }
}

/// Transforme les documents lus en lignes, dans l'ordre reçu.
/// La requête trie déjà par date, la plus récente d'abord.
List<WalletLedgerEntry> ledgerEntriesFromMaps(
  Iterable<Map<String, dynamic>> maps,
) =>
    List.unmodifiable(maps.map(WalletLedgerEntry.fromMap));

WalletLedgerSource? _liveLedger;

/// Historique réel, branché sur Firestore et la connexion anonyme. Une seule instance.
WalletLedgerSource liveWalletLedgerSource() =>
    _liveLedger ??= FirestoreWalletLedgerSource(uid: firebaseAnonymousSignIn());
