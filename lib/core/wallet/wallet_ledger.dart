/// Historique des pièces (issue #1934) : une ligne par gain ou dépense, écrite par le serveur.
///
/// `wallets/{uid}/ledger/{id}` : { type, amount, balance, createdAt, roomId?, transactionId? }.
/// Le montant est signé : + pour une pub vue, - pour une entrée payée en partie.
enum WalletLedgerType { ad, entry, other }

class WalletLedgerEntry {
  const WalletLedgerEntry({
    required this.type,
    required this.amount,
    required this.balance,
    required this.createdAt,
    this.roomId,
  });

  final WalletLedgerType type;

  /// Montant signé (+30 pour une pub, -10 pour une entrée).
  final int amount;

  /// Solde juste après cette opération.
  final int balance;

  /// Date de l'opération, en millisecondes depuis l'époque (heure de l'appareil).
  final int createdAt;

  /// Salle concernée, pour une entrée payée.
  final String? roomId;

  bool get isGain => amount > 0;

  /// Lit une ligne Firestore. Un type inconnu devient [WalletLedgerType.other] (jamais une erreur).
  factory WalletLedgerEntry.fromMap(Map<String, dynamic> data) {
    final rawType = data['type'] as String?;
    return WalletLedgerEntry(
      type: switch (rawType) {
        'ad' => WalletLedgerType.ad,
        'entry' => WalletLedgerType.entry,
        _ => WalletLedgerType.other,
      },
      amount: (data['amount'] as num?)?.toInt() ?? 0,
      balance: (data['balance'] as num?)?.toInt() ?? 0,
      createdAt: (data['createdAt'] as num?)?.toInt() ?? 0,
      roomId: data['roomId'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WalletLedgerEntry &&
      other.type == type &&
      other.amount == amount &&
      other.balance == balance &&
      other.createdAt == createdAt &&
      other.roomId == roomId;

  @override
  int get hashCode => Object.hash(type, amount, balance, createdAt, roomId);
}

/// Nombre maximal de lignes affichées dans l'écran Portefeuille.
const int kLedgerPageSize = 30;
