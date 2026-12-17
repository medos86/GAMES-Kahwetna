// Tests de la lecture de l'historique (issue #1934). Pas de Firestore réel : la requête
// elle-même n'est pas exécutée ici, seule la transformation des données l'est.
import 'package:flutter_test/flutter_test.dart';
import 'package:kahwetne/core/wallet/wallet_ledger.dart';
import 'package:kahwetne/core/wallet/wallet_ledger_source.dart';

void main() {
  test('sans uid, historique vide sans toucher à Firestore', () async {
    final source = FirestoreWalletLedgerSource(uid: Future.value(null));
    expect(await source.watch().first, isEmpty);
  });

  test('les documents deviennent des lignes, dans l\'ordre reçu', () {
    final rows = ledgerEntriesFromMaps([
      {'type': 'ad', 'amount': 30, 'balance': 30, 'createdAt': 2},
      {
        'type': 'entry',
        'amount': -10,
        'balance': 20,
        'createdAt': 1,
        'roomId': 'R1',
      },
    ]);
    expect(rows.map((r) => r.amount), [30, -10]);
    expect(rows.last.roomId, 'R1');
  });

  test('la liste renvoyée ne peut pas être modifiée', () {
    final rows = ledgerEntriesFromMaps(const []);
    expect(
      () => rows.add(WalletLedgerEntry.fromMap({})),
      throwsUnsupportedError,
    );
  });
}
